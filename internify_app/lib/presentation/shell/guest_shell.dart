import 'package:flutter/material.dart';

import '../features/auth/login_screen.dart';
import '../features/auth/signup_screen.dart';
import '../features/home/home_screen.dart';
import '../features/jobs/browse_screen.dart';
import '../features/notifications/inbox_screen.dart';
import 'app_shell.dart';
import 'navigation.dart';

/// Main screen for signed-out visitors: Home and Browse.
class GuestShell extends StatefulWidget {
  const GuestShell({super.key});

  @override
  State<GuestShell> createState() => _GuestShellState();
}

class _GuestShellState extends State<GuestShell> {
  int index = 0;
  String searchQuery = '';

  void _showBrowse([String query = '']) => setState(() {
        searchQuery = query;
        index = 1;
      });

  @override
  Widget build(BuildContext context) => AppShell(
        index: index,
        onSelect: (i) => setState(() => index = i),
        tabs: [
          NavTab(
            key: 'home', label: 'Home', icon: Icons.home_outlined, selectedIcon: Icons.home_rounded,
            page: HomeScreen(onBrowse: _showBrowse),
          ),
          NavTab(
            key: 'browse', label: 'Browse', icon: Icons.search_rounded, selectedIcon: Icons.search_rounded,
            page: BrowseScreen(key: ValueKey(searchQuery), initialQuery: searchQuery),
          ),
        ],
        actions: [
          IconButton(tooltip: 'Demo inbox', icon: const Icon(Icons.mail_outline_rounded), onPressed: () => pushScreen(context, const InboxScreen())),
          TextButton(onPressed: () => pushScreen(context, const LoginScreen()), child: const Text('Login')),
          FilledButton(
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), minimumSize: const Size(0, 38)),
            onPressed: () => pushScreen(context, const SignupScreen()),
            child: const Text('Sign Up'),
          ),
        ],
      );
}
