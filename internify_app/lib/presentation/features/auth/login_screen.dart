import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/theme/app_colors.dart';
import '../../shell/navigation.dart';
import '../../widgets/feedback.dart';
import 'auth_frame.dart';
import 'forgot_password_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool hidePassword = true;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void _login() {
    if (!formKey.currentState!.validate()) return;
    if (runAction(context, () => app.auth.login(email.text, password.text))) finishAuth(context, 'Welcome back!');
  }

  void _demoLogin(String demoEmail, String name) {
    if (runAction(context, () => app.auth.loginAsDemo(demoEmail))) finishAuth(context, 'Welcome, $name!');
  }

  @override
  Widget build(BuildContext context) => AuthFrame(
        title: 'Welcome back',
        subtitle: 'Log in to continue to Internify',
        children: [
          Form(
            key: formKey,
            child: Column(children: [
              TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: password,
                obscureText: hidePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    icon: Icon(hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => hidePassword = !hidePassword),
                  ),
                ),
                validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
                onFieldSubmitted: (_) => _login(),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          FilledButton(onPressed: _login, child: const Text('Log in')),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: () => pushScreen(context, const ForgotPasswordScreen()), child: const Text('Forgot password?')),
          ),
          Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
            const Text('No account?', style: TextStyle(color: AppColors.muted)),
            TextButton(
              onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const SignupScreen())),
              child: const Text('Sign up'),
            ),
          ]),
          const SizedBox(height: 8),
          _DemoAccounts(onPick: _demoLogin),
        ],
      );
}

/// One-tap login for the three demo accounts.
class _DemoAccounts extends StatelessWidget {
  const _DemoAccounts({required this.onPick});
  final void Function(String email, String name) onPick;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Demo accounts (password: 123456)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 4, children: [
            ActionChip(label: const Text('🎓 Student'), onPressed: () => onPick('student@internify.com', 'Ayesha')),
            ActionChip(label: const Text('🏢 Employer'), onPressed: () => onPick('employer@internify.com', 'TechNova')),
            ActionChip(label: const Text('🛡 Admin'), onPressed: () => onPick('admin@internify.com', 'Admin')),
          ]),
        ]),
      );
}
