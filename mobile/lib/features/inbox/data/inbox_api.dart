import 'package:flutter/services.dart';

import '../../../core/backend/backend.dart';
import '../../catalog/domain/catalog.dart';

/// A news item written in the back-office (ADR-056).
class Notice {
  Notice.fromJson(Map<String, Object?> json)
    : id = json['id']! as String,
      title = LocalizedText.fromJson(json['title']),
      body = LocalizedText.fromJson(json['body']),
      link = json['link'] as String?,
      publishedAt = DateTime.parse(json['published_at']! as String);

  final String id;
  final LocalizedText title;
  final LocalizedText body;

  /// A screen of the app (`/premium`, `/theme/...`), never a web address.
  final String? link;
  final DateTime publishedAt;
}

/// The back-office's public setting `notifications`.
class NewsSettings {
  NewsSettings.fromJson(Object? json) : this._(json is Map<String, Object?> ? json : const {});

  NewsSettings._(Map<String, Object?> json)
    : newContent = json['newContent'] != false,
      checkIntervalHours = ((json['checkIntervalHours'] as num?)?.toInt() ?? 12).clamp(1, 168);

  /// False stops the background check on every phone.
  final bool newContent;
  final int checkIntervalHours;
}

/// The news in progress for the user's audience: everyone, plus subscribers or free users.
class InboxApi {
  const InboxApi(this.backend);

  final Backend? backend;

  Future<List<Notice>> notices({required bool plus}) async {
    final rows = await (backend ?? (throw const ServerUnavailable())).client
        .from('notifications')
        .select('id,title,body,link,published_at')
        .inFilter('audience', ['all', if (plus) 'plus' else 'free'])
        .order('published_at')
        .limit(30);
    return [for (final row in rows) Notice.fromJson(row)];
  }
}

/// Android's side of the news (NewsChannel.kt): the background check and its permission.
class NewsBridge {
  const NewsBridge();

  static const _channel = MethodChannel('keyzavia/news');

  /// Asks Android to show notifications (Android 13+ asks the user); true when allowed.
  Future<bool> allow() async => await _channel.invokeMethod<bool>('allow') ?? false;

  /// Checks every [hours] hours for news newer than [since], with the public key only.
  Future<void> schedule({
    required String server,
    required String key,
    required int hours,
    required bool plus,
    required DateTime since,
  }) => _channel.invokeMethod<void>('schedule', {
    'server': server,
    'key': key,
    'hours': hours,
    'plus': plus,
    'since': since.toUtc().toIso8601String(),
  });

  Future<void> cancel() => _channel.invokeMethod<void>('cancel');

  /// Android's notification settings for Keyzavia.
  Future<void> openSettings() => _channel.invokeMethod<void>('openSettings');
}
