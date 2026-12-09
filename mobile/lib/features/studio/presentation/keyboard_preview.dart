import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/platform/keyboard_bridge.dart';
import '../../../l10n/app_localizations.dart';

/// The real keyboard (its Android view, KeyboardPreviewFactory.kt) showing [theme], which does not
/// need to be applied. Keys react with the theme's effect, sound and vibration; what they type is
/// echoed above them, in memory only, for the user to try the keyboard (INTAKE §9, step 10).
class KeyboardPreview extends StatefulWidget {
  const KeyboardPreview({super.key, required this.theme});

  final PreviewTheme theme;

  /// The keyboard's height in dp: strip 44, four rows of 52 and 8 of padding, smaller in
  /// landscape (KeyboardGeometry.kt, KeyboardView.metricsFor).
  static double heightFor(Orientation orientation) =>
      orientation == Orientation.portrait ? 260 : 44 * 0.8 + 4 * 52 * 0.72 + 8;

  @override
  State<KeyboardPreview> createState() => _KeyboardPreviewState();
}

class _KeyboardPreviewState extends State<KeyboardPreview> {
  static const _maxEcho = 40;
  MethodChannel? _channel;
  final _typed = ValueNotifier('');

  void _created(int id) {
    _channel = MethodChannel('keyzavia/keyboard_preview/$id')
      ..setMethodCallHandler((call) async {
        final text = call.arguments as String?;
        final typed = text == null
            ? _typed.value.characters.skipLast(1).string
            : _typed.value + text;
        _typed.value = typed.characters.takeLast(_maxEcho).string;
      });
  }

  @override
  void didUpdateWidget(KeyboardPreview old) {
    super.didUpdateWidget(old);
    if (old.theme != widget.theme) _channel?.invokeMethod<bool>('show', widget.theme.toMap());
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final height = KeyboardPreview.heightFor(MediaQuery.orientationOf(context));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          color: theme.colorScheme.surfaceContainerHighest,
          child: ValueListenableBuilder(
            valueListenable: _typed,
            builder: (context, typed, _) => Text(
              typed.isEmpty ? AppLocalizations.of(context).studioTryKeys : typed,
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
              style: typed.isEmpty
                  ? theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)
                  : theme.textTheme.bodyLarge,
            ),
          ),
        ),
        SizedBox(
          height: height,
          // Widget tests run on the computer, where there is no Android view.
          child: Platform.isAndroid
              ? AndroidView(
                  viewType: 'keyzavia/keyboard_preview',
                  creationParams: widget.theme.toMap(),
                  creationParamsCodec: const StandardMessageCodec(),
                  onPlatformViewCreated: _created,
                )
              : const ColoredBox(color: Colors.black12),
        ),
      ],
    );
  }
}
