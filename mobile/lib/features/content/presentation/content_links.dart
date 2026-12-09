import 'package:flutter/material.dart';

import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';

/// The screens of emojis, stickers, fonts and sounds: icon, title, subtitle, route.
List<(IconData, String, String, String)> contentLinks(AppLocalizations l10n) => [
  (Icons.emoji_emotions_outlined, l10n.emojisTitle, l10n.emojisSubtitle, Routes.emojis),
  (Icons.sticky_note_2_outlined, l10n.stickersTitle, l10n.stickersSubtitle, Routes.stickers),
  (Icons.font_download_outlined, l10n.fontsTitle, l10n.fontsSubtitle, Routes.fonts),
  (Icons.music_note_outlined, l10n.soundsTitle, l10n.soundsSubtitle, Routes.sounds),
];
