import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../shell/navigation.dart';
import '../../widgets/app_card.dart';
import '../../widgets/live.dart';
import '../../widgets/section_widgets.dart';

/// In-app notifications (the bell icon). Opening the screen marks everything as read,
/// but notifications that were unread when it opened stay highlighted until you leave.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final String userId = app.repo.currentUser!.id;
  late final Set<String> unreadOnOpen =
      app.notifications.forUser(userId).where((n) => !n.read).map((n) => n.id).toSet();

  @override
  void initState() {
    super.initState();
    // After the first frame: marking as read rebuilds listeners (the bell badge).
    Future.microtask(() => app.notifications.markAllRead(userId));
  }

  @override
  Widget build(BuildContext context) => Live(
        builder: (context) {
          final notifications = app.notifications.forUser(userId);
          return Scaffold(
            appBar: AppBar(title: const Text('Notifications')),
            body: PageBody(children: [
              if (notifications.isEmpty) const EmptyState('No notifications yet.', icon: Icons.notifications_none_rounded),
              for (final n in notifications)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    onTap: () => openLink(context, n.link),
                    color: unreadOnOpen.contains(n.id) ? AppColors.primaryLight : AppColors.surface,
                    child: Row(children: [
                      if (unreadOnOpen.contains(n.id))
                        Container(width: 8, height: 8, margin: const EdgeInsets.only(right: 12), decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(n.text, style: const TextStyle(fontSize: 14, height: 1.35)),
                          const SizedBox(height: 2),
                          Text(formatDate(n.createdAt), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ]),
                      ),
                    ]),
                  ),
                ),
            ]),
          );
        },
      );
}
