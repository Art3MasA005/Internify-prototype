import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/user.dart';
import '../../../services/auth_service.dart';
import '../../widgets/feedback.dart';
import 'auth_frame.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, this.role = UserRole.student});
  final UserRole role;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  late UserRole role = widget.role;
  final name = TextEditingController();
  final email = TextEditingController();
  final detail = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool agreed = false;

  bool get isEmployer => role == UserRole.employer;

  @override
  void dispose() {
    for (final c in [name, email, detail, phone, password]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!formKey.currentState!.validate()) return;
    if (!agreed) {
      showToast(context, 'Please accept the Terms of Use and Privacy Policy.', error: true);
      return;
    }
    final request = SignUpRequest(
      role: role, name: name.text, email: email.text, detail: detail.text, phone: phone.text.trim(), password: password.text,
    );
    if (runAction(context, () => app.auth.signUp(request))) {
      finishAuth(context, 'Account created! Verify your email using the link in the Demo inbox.');
    }
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  @override
  Widget build(BuildContext context) => AuthFrame(
        title: 'Create your account',
        children: [
          SegmentedButton<UserRole>(
            segments: const [
              ButtonSegment(value: UserRole.student, label: Text('🎓 Student')),
              ButtonSegment(value: UserRole.employer, label: Text('🏢 Employer')),
            ],
            selected: {role},
            onSelectionChanged: (s) => setState(() => role = s.first),
          ),
          Form(
            key: formKey,
            child: Column(children: [
              const SizedBox(height: 16),
              TextFormField(controller: name, decoration: InputDecoration(labelText: isEmployer ? 'Company name' : 'Full name'), validator: _required),
              const SizedBox(height: 14),
              TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: isEmployer ? 'Official email' : 'Email'),
                validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: detail,
                decoration: InputDecoration(
                  labelText: isEmployer ? 'Company website / Facebook page' : 'University',
                  hintText: isEmployer ? 'https://' : 'e.g. Green University of Bangladesh',
                ),
                validator: _required,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Mobile number (optional, for SMS alerts)', hintText: '+8801XXXXXXXXX'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password', hintText: 'At least 6 characters'),
                validator: (v) => (v == null || v.length < 6) ? 'At least 6 characters' : null,
              ),
            ]),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppColors.primary,
            value: agreed,
            onChanged: (v) => setState(() => agreed = v ?? false),
            title: const Text('I agree to the Terms of Use and Privacy Policy', style: TextStyle(fontSize: 13)),
          ),
          FilledButton(onPressed: _submit, child: const Text('Create account')),
          Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
            const Text('Already have an account?', style: TextStyle(color: AppColors.muted)),
            TextButton(
              onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
              child: const Text('Log in'),
            ),
          ]),
        ],
      );
}
