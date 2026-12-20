import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../shell/navigation.dart';
import '../../widgets/app_card.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/fade_in.dart';

/// Shared layout of the login / sign-up / reset screens: a centred card on a soft background.
class AuthFrame extends StatelessWidget {
  const AuthFrame({super.key, required this.title, this.subtitle, required this.children});

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const BrandMark(), shape: const Border(bottom: BorderSide(color: AppColors.border))),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: FadeIn(
                child: AppCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -.5, color: AppColors.ink)),
                    if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(subtitle!, style: const TextStyle(color: AppColors.muted))),
                    const SizedBox(height: 16),
                    ...children,
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

/// After a successful sign-in / sign-up: go back to the main screen and greet the user.
void finishAuth(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  popToRoot(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
