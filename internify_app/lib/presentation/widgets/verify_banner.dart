import 'package:flutter/material.dart';

import '../../app/app_container.dart';
import '../../domain/entities/user.dart';
import '../features/notifications/inbox_screen.dart';
import '../shell/navigation.dart';
import 'feedback.dart';
import 'section_widgets.dart';

/// Reminder shown until the user confirms their email address.
class VerifyEmailBanner extends StatelessWidget {
  const VerifyEmailBanner(this.user, {super.key});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    if (user.emailVerified) return const SizedBox.shrink();
    return InfoBanner(
      warning: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Please verify your email to apply or post.'),
        Wrap(spacing: 8, children: [
          TextButton(onPressed: () => pushScreen(context, const InboxScreen()), child: const Text('Open demo inbox')),
          TextButton(
            onPressed: () => runAction(context, app.auth.resendVerificationEmail, success: 'Verification email sent. Open the demo inbox.'),
            child: const Text('Resend email'),
          ),
        ]),
      ]),
    );
  }
}
