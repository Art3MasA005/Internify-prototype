import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/theme/app_colors.dart';
import '../../shell/navigation.dart';
import '../../widgets/feedback.dart';
import 'auth_frame.dart';
import 'forgot_password_screen.dart';

/// Opened from the reset link in the Demo inbox.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen(this.token, {super.key});
  final String token;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final password = TextEditingController();
  final confirmation = TextEditingController();

  @override
  void dispose() {
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  void _update() {
    if (password.text != confirmation.text) {
      showToast(context, 'Passwords do not match.', error: true);
      return;
    }
    if (runAction(context, () => app.auth.resetPassword(widget.token, password.text))) {
      finishAuth(context, 'Password updated. Please log in.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!app.auth.isResetTokenValid(widget.token)) {
      return AuthFrame(title: 'Link expired', subtitle: 'This reset link is invalid or has expired.', children: [
        FilledButton(
          onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
          child: const Text('Request a new link'),
        ),
      ]);
    }
    return AuthFrame(title: 'Choose a new password', children: [
      TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'New password')),
      const SizedBox(height: 14),
      TextField(controller: confirmation, obscureText: true, decoration: const InputDecoration(labelText: 'Confirm password')),
      const SizedBox(height: 18),
      FilledButton(onPressed: _update, child: const Text('Update password')),
      const SizedBox(height: 4),
      TextButton(onPressed: () => popToRoot(context), child: const Text('Cancel', style: TextStyle(color: AppColors.muted))),
    ]);
  }
}
