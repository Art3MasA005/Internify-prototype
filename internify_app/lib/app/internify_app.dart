import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../presentation/shell/guest_shell.dart';
import '../presentation/shell/role_shell.dart';
import '../presentation/widgets/live.dart';
import 'app_container.dart';

class InternifyApp extends StatelessWidget {
  const InternifyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Internify',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const _Root(),
      );
}

/// Signed-out visitors get the public shell; signed-in users get a role-specific shell.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) => Live(
        builder: (context) {
          final user = app.repo.currentUser;
          return user == null ? const GuestShell() : RoleShell(key: ValueKey(user.id), user: user);
        },
      );
}
