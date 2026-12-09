import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/keyboard_bridge.dart';
import '../domain/emoji_catalog.dart';

/// The emojis the phone can draw, named in its language (English otherwise).
final emojiCatalogProvider = FutureProvider<EmojiCatalog>((ref) async {
  final phone = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  final language = const ['fr', 'it'].contains(phone) ? phone : 'en';
  Future<String> load(String file) => rootBundle.loadString('${EmojiCatalog.folder}/$file');
  final [list, ...names] = await Future.wait([
    load('emoji.txt'),
    load('$language.txt'),
    if (language != 'en') load('en.txt'),
  ]);
  final catalog = EmojiCatalog.parse(list, names);
  final values = catalog.values;
  final drawable = await ref.read(keyboardBridgeProvider).hasGlyphs(values);
  return catalog.only({
    for (final (index, value) in values.indexed)
      if (index < drawable.length && drawable[index]) value,
  });
});
