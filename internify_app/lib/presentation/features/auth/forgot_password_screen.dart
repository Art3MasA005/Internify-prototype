import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../widgets/feedback.dart';
import '../notifications/inbox_screen.dart';
import 'auth_frame.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final email = TextEditingController();

  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  void _send() {
    if (!email.text.contains('@')) {
      showToast(context, 'Enter a valid email.', error: true);
      return;
    }
    app.auth.requestPasswordReset(email.text);
    showToast(context, 'If that email is registered, a reset link has been sent. Check the Demo inbox.');
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const InboxScreen()));
  }

  @override
  Widget build(BuildContext context) => AuthFrame(
        title: 'Reset your password',
        subtitle: 'Enter your account email and we will send you a reset link.',
        children: [
          TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
          const SizedBox(height: 18),
          FilledButton(onPressed: _send, child: const Text('Send reset link')),
        ],
      );
}
