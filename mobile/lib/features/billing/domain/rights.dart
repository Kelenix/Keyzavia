import 'dart:convert';

import '../../catalog/domain/catalog.dart';

enum RightScope { plus, removeAds, content }

enum RightSource { purchase, subscription, reward }

/// One right granted by the server: Keyzavia Plus, the removal of ads, or one catalog item.
class Right {
  const Right({required this.scope, required this.source, this.kind, this.slug, this.until});

  factory Right.fromJson(Map<String, Object?> json) => Right(
    scope: switch (json['scope']) {
      'plus' => RightScope.plus,
      'remove_ads' => RightScope.removeAds,
      _ => RightScope.content,
    },
    source: switch (json['source']) {
      'subscription' => RightSource.subscription,
      'reward' => RightSource.reward,
      _ => RightSource.purchase,
    },
    kind: ContentKind.values.where((kind) => kind.wire == json['kind']).firstOrNull,
    slug: json['slug'] as String?,
    until: switch (json['until']) {
      final int seconds => DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true),
      _ => null,
    },
  );

  final RightScope scope;
  final RightSource source;
  final ContentKind? kind;
  final String? slug;

  /// Null: for ever (a one-time purchase).
  final DateTime? until;

  bool activeAt(DateTime now) => until == null || until!.isAfter(now);
}

/// What the user may use beyond the free content (ADR-044). It comes from the server as a signed
/// token, which the keyboard checks itself; the app reads the same token without checking it,
/// since it got it from the server over its own session.
class Rights {
  const Rights({this.items = const [], this.expiresAt, this.token});

  /// The rights carried by [token]; none if it cannot be read.
  factory Rights.fromToken(String token) {
    try {
      final payload = token.split('.')[1];
      final json =
          jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(payload))))
              as Map<String, Object?>;
      return Rights(
        items: [
          for (final item in (json['rights']! as List).cast<Map<String, Object?>>())
            Right.fromJson(item),
        ],
        expiresAt: DateTime.fromMillisecondsSinceEpoch((json['exp']! as int) * 1000, isUtc: true),
        token: token,
      );
    } on Object {
      return const Rights();
    }
  }

  final List<Right> items;

  /// After this, the offline copy is no longer trusted (the app renews it when it is online).
  final DateTime? expiresAt;
  final String? token;

  Iterable<Right> _active(DateTime now) =>
      expiresAt != null && expiresAt!.isAfter(now) ? items.where((r) => r.activeAt(now)) : const [];

  bool hasPlus(DateTime now) => _active(now).any((right) => right.scope == RightScope.plus);

  /// Keyzavia Plus or the removal of ads: no ads at all (§13).
  bool adFree(DateTime now) => _active(now).any((right) => right.scope != RightScope.content);

  /// The right that unlocks this item by itself (a purchase or a rewarded video), if any; a
  /// permanent one before a temporary one.
  Right? rightTo(ContentKind kind, String slug, DateTime now) => _active(now)
      .where((right) => right.kind == kind && right.slug == slug)
      .fold<Right?>(null, (best, right) => best == null || right.until == null ? right : best);

  /// Free items for everyone; premium ones with Keyzavia Plus or their own right; items sold
  /// on their own with their own right only (H4).
  bool allows(ContentKind kind, String slug, ContentAccess access, DateTime now) =>
      access == ContentAccess.free ||
      (access == ContentAccess.premium && hasPlus(now)) ||
      rightTo(kind, slug, now) != null;

  bool allowsItem(Downloadable item, DateTime now) =>
      allows(item.kind, item.slug, item.access, now);

  /// Items unlocked for a while by a rewarded video.
  List<Right> rewards(DateTime now) => [
    ..._active(now).where((right) => right.source == RightSource.reward),
  ];

  /// When the next right ends, to refresh what the screens show at that moment.
  DateTime? nextChange(DateTime now) =>
      [
            ?expiresAt,
            for (final right in items) ?right.until,
          ]
          .where((date) => date.isAfter(now))
          .fold<DateTime?>(
            null,
            (first, date) => first == null || date.isBefore(first) ? date : first,
          );
}
