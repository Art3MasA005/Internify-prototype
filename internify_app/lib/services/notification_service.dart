import '../core/ids.dart';
import '../domain/entities/notification.dart';
import '../domain/entities/outbox_message.dart';
import '../domain/entities/user.dart';
import 'service_base.dart';

/// Creates in-app notifications and "delivers" them by email / SMS.
///
/// Delivered messages go to the outbox, which the Demo inbox screen shows.
/// A real mail/SMS gateway replaces [sendMessage] later.
///
/// Note: methods that only *add* data ([notify], [sendMessage]) do not save;
/// the calling service saves once at the end of its own action.
class NotificationService extends Service {
  NotificationService(super.repo);

  /// In-app notification, plus email/SMS according to the user's settings.
  void notify(AppUser user, String text, String link) {
    repo.data.notifications.insert(
      0,
      AppNotification(id: newId('n'), userId: user.id, text: text, link: link, createdAt: DateTime.now()),
    );
    if (user.prefs.email) {
      sendMessage(MessageChannel.email, user.email, 'Internify notification', text, link);
    }
    if (user.prefs.sms && user.phone.isNotEmpty) {
      sendMessage(MessageChannel.sms, user.phone, '', text, link);
    }
  }

  /// Notify every admin.
  void notifyAdmins(String text, String link) {
    for (final admin in repo.data.users.where((u) => u.isAdmin)) {
      notify(admin, text, link);
    }
  }

  void sendMessage(MessageChannel channel, String to, String subject, String text, String link) {
    final outbox = repo.data.outbox;
    outbox.insert(
      0,
      OutboxMessage(
        id: newId('m'), channel: channel, to: to, subject: subject, text: text, link: link, createdAt: DateTime.now(),
      ),
    );
    if (outbox.length > 200) outbox.removeRange(200, outbox.length);
  }

  // ---- reading ----
  List<AppNotification> forUser(String userId) =>
      repo.data.notifications.where((n) => n.userId == userId).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  int unreadCount(String userId) => repo.data.notifications.where((n) => n.userId == userId && !n.read).length;

  void markAllRead(String userId) {
    for (final n in repo.data.notifications.where((n) => n.userId == userId)) {
      n.read = true;
    }
    repo.commit();
  }

  /// Messages shown in the Demo inbox: the user's own, or everything when signed out.
  List<OutboxMessage> inboxFor(AppUser? user) {
    final all = repo.data.outbox.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (user == null) return all;
    return all.where((m) => m.to == user.email || (user.phone.isNotEmpty && m.to == user.phone)).toList();
  }
}
