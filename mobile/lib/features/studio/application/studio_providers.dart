import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/keyboard_bridge.dart';
import '../../billing/application/billing_providers.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog.dart';
import '../../content/application/keyboard_content.dart';
import '../../keyboard/application/keyboard_providers.dart';
import '../../themes/application/theme_providers.dart';
import '../data/studio_repository.dart';
import '../domain/studio_style.dart';
import '../domain/studio_theme.dart';

final studioRepositoryProvider = Provider<StudioRepository>(
  (ref) => StudioRepository(Directory('${ref.watch(platformInfoProvider).filesDirectory}/studio')),
);

/// From the saved catalog; the defaults of H6 when it was never downloaded.
final studioLimitsProvider = Provider<StudioLimits>(
  (ref) => ref.watch(rightsProvider.select((rights) => rights.hasPlus(DateTime.now())))
      ? StudioLimits.plus
      : StudioLimits.fromJson(ref.watch(catalogProvider).value?.catalog.settings['free_limits']),
);

/// The user's limit of themes is reached: one must be deleted before another is created.
class StudioLimitReached implements Exception {
  const StudioLimitReached();
}

/// Themes made in the Studio, the last changed first.
class StudioThemesNotifier extends AsyncNotifier<List<StudioTheme>> {
  @override
  Future<List<StudioTheme>> build() => ref.watch(studioRepositoryProvider).list();

  /// Applies [theme], downloading its font or sound again if they were deleted meanwhile.
  Future<void> apply(StudioTheme theme) async {
    final folder = ref.read(studioRepositoryProvider).folderOf(theme.id);
    final style = theme.style;
    await ref.read(appliedThemeProvider.notifier).applyStudio(
      theme.appliedKey,
      style.toThemeJson(),
      {
        if (style.background == BackgroundKind.image)
          'theme/${StudioStyle.backgroundFile}': File(
            '${folder.path}/${StudioStyle.backgroundFile}',
          ),
        ...await _contentFiles(ref, style, download: true),
      },
    );
  }

  /// The keyboard goes back to its default theme if it showed this one.
  Future<void> delete(StudioTheme theme) async {
    if (ref.read(appliedThemeProvider) == theme.appliedKey) {
      await ref.read(appliedThemeProvider.notifier).apply(null);
    }
    await ref.read(studioRepositoryProvider).delete(theme.id);
    state = AsyncData([...(await future).where((other) => other.id != theme.id)]);
  }

  void _saved(StudioTheme theme) =>
      state = AsyncData([theme, ...?state.value?.where((other) => other.id != theme.id)]);
}

final studioThemesProvider = AsyncNotifierProvider<StudioThemesNotifier, List<StudioTheme>>(
  StudioThemesNotifier.new,
);

/// A theme being edited. Photos chosen meanwhile wait in the cache until it is saved.
class StudioDraft {
  const StudioDraft({
    required this.theme,
    required this.isNew,
    this.photo,
    this.background,
    this.font,
    this.sound,
    this.changed = false,
  });

  final StudioTheme theme;

  /// Not saved yet: it counts against the limit of themes when saved.
  final bool isNew;
  final File? photo;

  /// The photo cropped for the keyboard.
  final File? background;

  /// Files of the chosen catalog font and sound, for the preview.
  final File? font;
  final File? sound;

  /// Something changed since the last save.
  final bool changed;

  StudioStyle get style => theme.style;

  PreviewTheme preview(String language) => PreviewTheme(
    config: style.toThemeJson(),
    language: language,
    background: background?.path,
    font: font?.path,
    sound: sound?.path,
  );

  StudioDraft copyWith({
    StudioTheme? theme,
    bool? isNew,
    File? photo,
    File? background,
    File? Function()? font,
    File? Function()? sound,
    bool changed = true,
  }) => StudioDraft(
    theme: theme ?? this.theme,
    isNew: isNew ?? this.isNew,
    photo: photo ?? this.photo,
    background: background ?? this.background,
    font: font == null ? this.font : font(),
    sound: sound == null ? this.sound : sound(),
    changed: changed,
  );
}

/// Edits the theme [id], or a new one when it is null.
class StudioEditor extends AsyncNotifier<StudioDraft> {
  StudioEditor(this.id);

  final String? id;

  /// New pictures get new names: the preview reloads a picture when its path changes.
  int _pictures = 0;

  late Directory _drafts;

  @override
  Future<StudioDraft> build() async {
    final drafts = _drafts = Directory('${ref.read(platformInfoProvider).cacheDirectory}/studio');
    ref.onDispose(() => drafts.delete(recursive: true).ignore());
    final saved = (await ref.read(
      studioThemesProvider.future,
    )).where((t) => t.id == id).firstOrNull;
    if (saved == null) {
      final now = DateTime.now();
      return StudioDraft(
        theme: StudioTheme(
          id: now.microsecondsSinceEpoch.toRadixString(36),
          name: '',
          updatedAt: now,
        ),
        isNew: true,
      );
    }
    final folder = ref.read(studioRepositoryProvider).folderOf(saved.id).path;
    final files = await _contentFiles(ref, saved.style, download: false);
    return StudioDraft(
      theme: saved,
      isNew: false,
      photo: saved.photoSize == null ? null : File('$folder/${StudioTheme.photoFile}'),
      background: saved.style.background == BackgroundKind.image
          ? File('$folder/${StudioStyle.backgroundFile}')
          : null,
      font: files['fonts/${saved.style.font}.ttf'],
      sound: files['sounds/${saved.style.sound}.wav'],
    );
  }

  StudioDraft get _draft => state.requireValue;

  void change(StudioStyle Function(StudioStyle style) update) =>
      state = AsyncData(_draft.copyWith(theme: _draft.theme.copyWith(style: update(_draft.style))));

  /// Lets the user choose a photo (Android's picker), then fits it to a keyboard of [keyboard]
  /// pixels. False if no photo was chosen.
  Future<bool> pickPhoto(Size keyboard) async {
    final out = File('${_drafts.path}/photo-${_pictures++}.jpg');
    final size = await ref.read(keyboardBridgeProvider).pickPhoto(out.path);
    if (size == null) return false;
    final theme = _draft.theme.copyWith(
      photoSize: size,
      crop: const PhotoCrop(),
      style: _draft.style.copyWith(background: BackgroundKind.image),
    );
    await _cropPhoto(_draft.copyWith(theme: theme, photo: out), keyboard);
    return true;
  }

  Future<void> crop(PhotoCrop crop, Size keyboard) =>
      _cropPhoto(_draft.copyWith(theme: _draft.theme.copyWith(crop: crop)), keyboard);

  Future<void> _cropPhoto(StudioDraft draft, Size keyboard) async {
    final out = File('${_drafts.path}/background-${_pictures++}.jpg');
    final area = draft.theme.crop.area(draft.theme.photoSize!, keyboard.aspectRatio);
    final cropped = await ref
        .read(keyboardBridgeProvider)
        .cropPhoto(draft.photo!.path, out.path, area, keyboard);
    if (!cropped) throw const UnreadablePhoto();
    state = AsyncData(draft.copyWith(background: out));
  }

  /// Downloads [font] first if needed; nothing changes while it is downloading elsewhere.
  Future<void> useFont(CatalogFont font) async {
    final file = font.isBundled ? null : await ref.read(keyboardContentProvider).fileOf(font);
    if (!font.isBundled && file == null) return;
    state = AsyncData(
      _draft.copyWith(
        theme: _draft.theme.copyWith(style: _draft.style.copyWith(font: font.slug)),
        font: () => file,
      ),
    );
  }

  /// Null: the keys make no sound of their own.
  Future<void> useSound(CatalogSound? sound) async {
    final file = sound == null ? null : await ref.read(keyboardContentProvider).fileOf(sound);
    if (sound != null && file == null) return;
    state = AsyncData(
      _draft.copyWith(
        theme: _draft.theme.copyWith(style: _draft.style.copyWith(sound: () => sound?.slug)),
        sound: () => file,
      ),
    );
  }

  /// Saves the theme as [name] with its picture, drawn by the keyboard.
  Future<StudioTheme> save(String name) async {
    final draft = _draft;
    final themes = ref.read(studioThemesProvider.notifier);
    if (draft.isNew && (await themes.future).length >= ref.read(studioLimitsProvider).themes) {
      throw const StudioLimitReached();
    }
    final theme = draft.theme.copyWith(name: name, updatedAt: DateTime.now());
    final repository = ref.read(studioRepositoryProvider);
    await repository.save(theme, photo: draft.photo, background: draft.background);
    final picture = File('${repository.folderOf(theme.id).path}/${StudioTheme.pictureFile}');
    final language = (await ref.read(keyboardSettingsProvider.future)).languages.first;
    await ref.read(keyboardBridgeProvider).renderTheme(draft.preview(language), picture.path);
    await FileImage(picture).evict();
    themes._saved(theme);
    state = AsyncData(draft.copyWith(theme: theme, isNew: false, changed: false));
    return theme;
  }
}

final studioEditorProvider = AsyncNotifierProvider.autoDispose
    .family<StudioEditor, StudioDraft, String?>(StudioEditor.new);

/// The catalog files [style] uses (font, key sound), by their path in the keyboard's folder.
/// Without [download], only those already on the phone.
Future<Map<String, File>> _contentFiles(
  Ref ref,
  StudioStyle style, {
  required bool download,
}) async {
  final catalog = ref.read(catalogProvider).value?.catalog;
  final content = ref.read(keyboardContentProvider);
  final files = <String, File>{};
  for (final (item, path) in <(Downloadable?, String)>[
    (
      catalog?.fonts.where((f) => f.slug == style.font && !f.isBundled).firstOrNull,
      'fonts/${style.font}.ttf',
    ),
    (catalog?.sounds.where((s) => s.slug == style.sound).firstOrNull, 'sounds/${style.sound}.wav'),
  ]) {
    if (item == null) continue;
    if (await content.fileOf(item, download: download) case final file?) files[path] = file;
  }
  return files;
}
