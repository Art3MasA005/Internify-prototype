import '../../core/json.dart';

/// An in-app notification (shown under the bell icon).
class AppNotification {
  AppNotification({
    required this.id,
    required this.userId,
    required this.text,
    required this.link,
    required this.createdAt,
    this.read = false,
  });

  final String id, userId, text;

  /// Where tapping it goes, e.g. `job/j1` (see [AppLink]).
  final String link;
  final DateTime createdAt;
  bool read;

  factory AppNotification.fromJson(Json j) => AppNotification(
        id: j['id'] as String,
        userId: j['userId'] as String,
        text: j['text'] as String,
        link: j['link'] as String,
        createdAt: dateFromMs(j['createdAt']),
        read: j['read'] as bool,
      );

  Json toJson() => {
        'id': id, 'userId': userId, 'text': text, 'link': link,
        'createdAt': createdAt.millisecondsSinceEpoch, 'read': read,
      };
}

/// Builds and reads the small "route strings" stored in notifications and emails.
abstract final class AppLink {
  static String job(String id) => 'job/$id';
  static String applicants(String jobId) => 'applicants/$jobId';
  static String verifyEmail(String token) => 'verify/$token';
  static String resetPassword(String token) => 'reset/$token';

  // Links to a bottom-navigation tab.
  static const dashboard = 'dashboard';
  static const applications = 'applications';
  static const profile = 'profile';
  static const admin = 'admin';

  /// "job/j1" -> kind "job", argument "j1".
  static (String kind, String arg) parse(String link) {
    final i = link.indexOf('/');
    return i < 0 ? (link, '') : (link.substring(0, i), link.substring(i + 1));
  }
}
