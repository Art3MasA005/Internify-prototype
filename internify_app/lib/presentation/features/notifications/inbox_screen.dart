import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/outbox_message.dart';
import '../../shell/navigation.dart';
import '../../widgets/app_card.dart';
import '../../widgets/live.dart';
import '../../widgets/pills.dart';
import '../../widgets/section_widgets.dart';

/// Demo inbox: the simulated emails and SMS the system "sent".
/// (Replaced by a real mail/SMS gateway once the backend exists.)
class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context) => Live(
        builder: (context) {
          final user = app.repo.currentUser;
          final messages = app.notifications.inboxFor(user);
          return Scaffold(
            appBar: AppBar(title: const Text('Demo inbox')),
            body: PageBody(children: [
              Text(
                "Internify's real email/SMS gateway is not connected in this prototype, so every message the system would send appears here. "
                '${user != null ? 'Showing messages sent to you.' : 'Log in to see only your own messages.'}',
                style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.45),
              ),
              const SizedBox(height: 14),
              if (messages.isEmpty) const EmptyState('No messages yet.', icon: Icons.mail_outline_rounded),
              for (final m in messages) Padding(padding: const EdgeInsets.only(bottom: 12), child: _MessageCard(m)),
            ]),
          );
        },
      );
}

class _MessageCard extends StatelessWidget {
  const _MessageCard(this.message);
  final OutboxMessage message;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            message.isSms ? const Pill('💬 SMS') : Pill.success('✉ Email'),
            const SizedBox(width: 8),
            Flexible(
              child: Text('to ${message.to} · ${formatDate(message.createdAt)}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11), overflow: TextOverflow.ellipsis),
            ),
          ]),
          if (message.subject.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 10), child: Text(message.subject, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15))),
          Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(message.text, style: const TextStyle(height: 1.4))),
          if (message.link.isNotEmpty)
            FilledButton.tonal(onPressed: () => openLink(context, message.link), child: const Text('Open link')),
        ]),
      );
}
