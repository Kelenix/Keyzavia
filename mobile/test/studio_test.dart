import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/core/platform/keyboard_bridge.dart';
import 'package:keyzavia/features/studio/data/studio_repository.dart';
import 'package:keyzavia/features/studio/domain/studio_style.dart';
import 'package:keyzavia/features/studio/domain/studio_theme.dart';

void main() {
  group('StudioStyle', () {
    test('a photo theme tells the keyboard its picture, brightness and choices', () {
      const style = StudioStyle(
        background: BackgroundKind.image,
        brightness: -0.25,
        shape: KeyShape.pill,
        keyColor: Color(0x80FFFFFF),
        borderWidth: 2,
        effect: PressEffect.none,
        font: 'comfortaa',
        vibration: false,
      );
      final json = style.toThemeJson();
      expect(json['schemaVersion'], 1);
      expect(json['background'], {
        'type': 'image',
        'color': '#1E2228',
        'image': 'background.jpg',
        'brightness': -0.25,
      });
      expect(json['keys'], {
        'shape': 'pill',
        'color': '#FFFFFF80',
        'opacity': 0.16,
        'border': {'color': '#FFFFFF', 'width': 2.0},
        'shadow': false,
      });
      expect(json['text'], {'color': '#FFFFFF', 'font': 'comfortaa'});
      expect(json['effects'], {'press': 'none'});
      expect(json.containsKey('sound'), isFalse);
      expect(json['haptics'], {'enabled': false, 'intensity': 0.5});
    });

    test('a gradient theme gives its colors, kind and direction; a sound its volume', () {
      final json = const StudioStyle(
        background: BackgroundKind.gradient,
        gradient: [Color(0xFF7C3AED), Color(0xFFEC4899), Color(0xFFFACC15)],
        angle: 90,
        sound: 'bubble',
        volume: 0.8,
      ).toThemeJson();
      expect(json['background'], {
        'type': 'gradient',
        'color': '#1E2228',
        'gradient': {
          'kind': 'linear',
          'colors': ['#7C3AED', '#EC4899', '#FACC15'],
          'angle': 90,
        },
      });
      expect(json['sound'], {'id': 'bubble', 'volume': 0.8});
    });

    test('keeps every choice, also those not in use', () {
      const style = StudioStyle(
        background: BackgroundKind.image,
        gradient: [Color(0xFF000000), Color(0xFFFFFFFF)],
        radial: true,
        shape: KeyShape.bubble,
        sound: 'typewriter',
        shadow: true,
      );
      final again = StudioStyle.fromJson(style.toJson());
      expect(again.toJson(), style.toJson());
      expect(StudioStyle.fromJson(const {}).toJson(), const StudioStyle().toJson());
    });

    test('copyWith can remove the sound', () {
      const style = StudioStyle(sound: 'bubble');
      expect(style.copyWith(sound: () => null).sound, isNull);
      expect(style.copyWith(shadow: true).sound, 'bubble');
    });
  });

  group('PhotoCrop', () {
    const photo = Size(4000, 2000);
    const aspect = 1080 / 682.5;

    test('shows the largest part of the photo with the keyboard proportions, centered', () {
      final area = const PhotoCrop().area(photo, aspect);
      expect(area.height, 2000);
      expect(area.width, closeTo(2000 * aspect, 0.01));
      expect(area.center, const Offset(2000, 1000));
    });

    test('a zoom shows a smaller part; the part never leaves the photo', () {
      final area = const PhotoCrop(zoom: 2, center: Offset(0, 1)).area(photo, aspect);
      expect(area.height, 1000);
      expect(area.left, 0);
      expect(area.bottom, 2000);
    });

    test('moves and zooms within bounds, and keeps the center reachable', () {
      final crop = const PhotoCrop().moved(photo, aspect, scale: 10, shift: const Offset(-5000, 0));
      expect(crop.zoom, PhotoCrop.maxZoom);
      expect(crop.area(photo, aspect).left, 0);
      final back = crop.moved(photo, aspect, shift: const Offset(100, 0));
      expect(back.area(photo, aspect).left, closeTo(100, 0.01));
    });

    test('is cut by Android within the photo, whatever the rounding', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final sent = <Map<Object?, Object?>>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('keyzavia/keyboard'),
        (call) async {
          sent.add(call.arguments as Map<Object?, Object?>);
          return true;
        },
      );
      await const KeyboardBridge().cropPhoto(
        'photo.jpg',
        'background.jpg',
        const Rect.fromLTRB(10.5, 0.5, 1080, 702),
        const Size(1080, 682.5),
      );
      final args = sent.single;
      expect((args['left']! as int) + (args['width']! as int), 1080);
      expect((args['top']! as int) + (args['height']! as int), 702);
      expect(args['outHeight'], 683);
    });

    test('is saved with the theme', () {
      final theme = StudioTheme(
        id: 'a1',
        name: 'Beach',
        updatedAt: DateTime.utc(2026, 12, 10),
        photoSize: photo,
        crop: const PhotoCrop(zoom: 1.5, center: Offset(0.25, 0.75)),
      );
      final again = StudioTheme.fromJson(theme.toJson());
      expect(again.toJson(), theme.toJson());
      expect(again.appliedKey, 'studio:a1');
    });
  });

  group('StudioRepository', () {
    late Directory temp;
    late StudioRepository repository;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('studio');
      repository = StudioRepository(Directory('${temp.path}/studio'));
    });
    tearDown(() => temp.delete(recursive: true));

    StudioTheme theme(String id, int day) =>
        StudioTheme(id: id, name: id, updatedAt: DateTime.utc(2026, 12, day));

    test('keeps the photos chosen while editing, and lists the last changed first', () async {
      final photo = await File('${temp.path}/draft.jpg').writeAsString('photo');
      await repository.save(theme('old', 1), photo: photo);
      await repository.save(theme('new', 2));
      // Saved again from its own folder: nothing to copy.
      final kept = File('${repository.folderOf('old').path}/${StudioTheme.photoFile}');
      await repository.save(theme('old', 1), photo: kept);

      expect(await kept.readAsString(), 'photo');
      expect([for (final t in await repository.list()) t.id], ['new', 'old']);
    });

    test('leaves out a save cut short, and deletes a theme with its files', () async {
      await repository.save(theme('a', 1));
      await repository.folderOf('broken').create(recursive: true);
      expect([for (final t in await repository.list()) t.id], ['a']);

      await repository.delete('a');
      expect(await repository.folderOf('a').exists(), isFalse);
      expect(await repository.list(), isEmpty);
    });
  });

  group('StudioLimits', () {
    test('defaults are those of H6', () {
      const limits = StudioLimits();
      expect(StudioLimits.fromJson(null).themes, 3);
      expect(limits.gradientColors, 2);
      expect(limits.shapes, {KeyShape.rounded, KeyShape.square, KeyShape.pill});
      expect(limits.allowsEffect(PressEffect.pop), isTrue);
      expect(limits.allowsEffect(PressEffect.glow), isFalse);
      expect(limits.radialGradients, isFalse);
    });

    test('reads the back-office setting', () {
      final limits = StudioLimits.fromJson({
        'customThemes': 5,
        'gradientColors': 3,
        'keyShapes': ['rounded', 'bubble', 'unknown'],
        'advancedEffects': true,
        'freeSounds': 3,
      });
      expect(limits.themes, 5);
      expect(limits.gradientColors, 3);
      expect(limits.shapes, {KeyShape.rounded, KeyShape.bubble});
      expect(limits.allowsEffect(PressEffect.ripple), isTrue);
    });
  });
}
