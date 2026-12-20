import 'package:flutter/material.dart';

import '../../app/app_container.dart';
import '../../domain/entities/notification.dart';
import '../features/auth/reset_password_screen.dart';
import '../features/employer/applicants_screen.dart';
import '../features/jobs/job_detail_screen.dart';
import '../widgets/feedback.dart';

/// Open a screen on top of the current one.
Future<T?> pushScreen<T>(BuildContext context, Widget screen) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => screen));

/// Go back to the main screen (the one with the bottom navigation bar).
void popToRoot(BuildContext context) => Navigator.of(context).popUntil((route) => route.isFirst);

/// Asks the main shell to switch to a tab ("dashboard", "applications", ...).
final tabRequest = ValueNotifier<String?>(null);

/// Opens whatever a notification or inbox message points at (see [AppLink]).
void openLink(BuildContext context, String link) {
  final (kind, arg) = AppLink.parse(link);
  switch (kind) {
    case 'job':
      pushScreen(context, JobDetailScreen(arg));
    case 'applicants':
      pushScreen(context, ApplicantsScreen(arg));
    case 'reset':
      pushScreen(context, ResetPasswordScreen(arg));
    case 'verify':
      runAction(context, () => app.auth.verifyEmail(arg), success: 'Email verified ✔');
    default: // a bottom-navigation tab
      popToRoot(context);
      tabRequest.value = kind;
  }
}
