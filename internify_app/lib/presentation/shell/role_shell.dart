import 'package:flutter/material.dart';

import '../../app/app_container.dart';
import '../../domain/entities/user.dart';
import '../features/admin/admin_screen.dart';
import '../features/employer/employer_dashboard.dart';
import '../features/employer/post_job_screen.dart';
import '../features/jobs/browse_screen.dart';
import '../features/notifications/inbox_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/student/applications_screen.dart';
import '../features/student/student_dashboard.dart';
import '../widgets/live.dart';
import 'app_shell.dart';
import 'navigation.dart';

/// Main screen for signed-in users. The tabs depend on the role.
class RoleShell extends StatefulWidget {
  const RoleShell({super.key, required this.user});
  final AppUser user;

  @override
  State<RoleShell> createState() => _RoleShellState();
}

class _RoleShellState extends State<RoleShell> {
  int index = 0;
  late final List<NavTab> tabs = _tabsFor(widget.user);

  List<NavTab> _tabsFor(AppUser user) {
    const browse = NavTab(key: 'browse', label: 'Browse', icon: Icons.search_rounded, selectedIcon: Icons.search_rounded, page: BrowseScreen());
    const profile = NavTab(key: 'profile', label: 'Profile', icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded, page: ProfileScreen());
    switch (user.role) {
      case UserRole.student:
        return [
          NavTab(
            key: 'dashboard', label: 'For you', icon: Icons.auto_awesome_outlined, selectedIcon: Icons.auto_awesome,
            page: StudentDashboard(onBrowse: () => _select('browse')),
          ),
          browse,
          const NavTab(key: 'applications', label: 'Applications', icon: Icons.assignment_outlined, selectedIcon: Icons.assignment_rounded, page: ApplicationsScreen()),
          profile,
        ];
      case UserRole.employer:
        return const [
          NavTab(key: 'dashboard', label: 'Dashboard', icon: Icons.dashboard_outlined, selectedIcon: Icons.dashboard_rounded, page: EmployerDashboard()),
          browse,
          NavTab(key: 'post', label: 'Post', icon: Icons.add_circle_outline_rounded, selectedIcon: Icons.add_circle_rounded, page: PostJobScreen()),
          NavTab(key: 'profile', label: 'Company', icon: Icons.business_outlined, selectedIcon: Icons.business_rounded, page: ProfileScreen()),
        ];
      case UserRole.admin:
        return const [
          NavTab(key: 'admin', label: 'Admin', icon: Icons.admin_panel_settings_outlined, selectedIcon: Icons.admin_panel_settings_rounded, page: AdminScreen()),
          browse,
          NavTab(key: 'profile', label: 'Account', icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded, page: ProfileScreen()),
        ];
    }
  }

  void _select(String key) {
    final i = tabs.indexWhere((t) => t.key == key);
    if (i >= 0) setState(() => index = i);
  }

  void _onTabRequest() {
    final key = tabRequest.value;
    if (key == null) return;
    tabRequest.value = null;
    _select(key);
  }

  @override
  void initState() {
    super.initState();
    tabRequest.addListener(_onTabRequest);
  }

  @override
  void dispose() {
    tabRequest.removeListener(_onTabRequest);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Live(
        builder: (context) {
          final unread = app.notifications.unreadCount(widget.user.id);
          return AppShell(
            tabs: tabs,
            index: index,
            onSelect: (i) => setState(() => index = i),
            actions: [
              IconButton(tooltip: 'Demo inbox', icon: const Icon(Icons.mail_outline_rounded), onPressed: () => pushScreen(context, const InboxScreen())),
              IconButton(
                tooltip: 'Notifications',
                icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_none_rounded)),
                onPressed: () => pushScreen(context, const NotificationsScreen()),
              ),
            ],
          );
        },
      );
}
