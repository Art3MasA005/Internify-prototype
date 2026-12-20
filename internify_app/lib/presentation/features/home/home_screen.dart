import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/user.dart';
import '../../shell/navigation.dart';
import '../../widgets/app_card.dart';
import '../../widgets/fade_in.dart';
import '../../widgets/live.dart';
import '../../widgets/section_widgets.dart';
import '../auth/signup_screen.dart';
import '../jobs/job_card.dart';
import 'home_hero.dart';

/// Landing page for visitors: hero, services, top opportunities, how it works.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onBrowse});

  /// Switch to the Browse tab, optionally with a search query.
  final void Function([String query]) onBrowse;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const allCategories = 'All Categories';
  String category = allCategories;

  @override
  Widget build(BuildContext context) => Live(
        builder: (context) {
          final jobs = app.jobs.openJobs
              .where((j) => category == allCategories || j.category == category)
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

          return ListView(children: [
            HomeHero(
              liveJobs: app.jobs.openJobs.length,
              verifiedEmployers: app.repo.data.users.where((u) => u.isEmployer && u.verified).length,
              students: app.repo.data.users.where((u) => u.isStudent).length,
              onSearch: (q) => widget.onBrowse(q),
              onBrowse: () => widget.onBrowse(),
              onPostJob: () => pushScreen(context, const SignupScreen(role: UserRole.employer)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const _Heading(eyebrow: 'WHAT WE DO', title: 'Our Services'),
                const _ServiceCard('🎓', 'For Students', 'Find the perfect internship to kickstart your career with our curated opportunities.'),
                const _ServiceCard('🏢', 'For Employers', "Discover talented students ready to contribute to your organization's success."),
                const _ServiceCard('🤝', 'Matching', 'Our smart matching connects students with ideal internship positions based on skills.'),
                const _Heading(eyebrow: 'OPPORTUNITIES', title: 'Top internship opportunities'),
                _CategoryChips(selected: category, onSelected: (c) => setState(() => category = c)),
                const SizedBox(height: 14),
                if (jobs.isEmpty) const EmptyState('No openings in this category yet.'),
                for (final (i, job) in jobs.take(6).indexed)
                  Padding(padding: const EdgeInsets.only(bottom: 14), child: FadeIn(index: i, child: JobCard(job))),
                Center(child: TextButton(onPressed: () => widget.onBrowse(), child: const Text('View all opportunities →'))),
                const _Heading(eyebrow: 'SIMPLE PROCESS', title: 'How It Works'),
                const _Step('1', 'Create an Account', 'Register as a student or employer'),
                const _Step('2', 'Find or Post', 'Students browse, employers post internships'),
                const _Step('3', 'Connect', 'Students apply, employers review applications'),
              ]),
            ),
          ]);
        },
      );
}

class _Heading extends StatelessWidget {
  const _Heading({required this.eyebrow, required this.title});
  final String eyebrow, title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 30, bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(eyebrow, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 11.5, letterSpacing: 1.6)),
          const SizedBox(height: 2),
          Text(title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700, letterSpacing: -.6, color: AppColors.ink)),
        ]),
      );
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard(this.icon, this.title, this.text);
  final String icon, title, text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppCard(
          child: Row(children: [
            Container(
              width: 50,
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(14)),
              child: Text(icon, style: const TextStyle(fontSize: 24)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: AppColors.ink)),
                Text(text, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              ]),
            ),
          ]),
        ),
      );
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.selected, required this.onSelected});
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 42,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final c in [_HomeScreenState.allCategories, ...kCategories])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(c, style: TextStyle(color: selected == c ? Colors.white : AppColors.text, fontSize: 13, fontWeight: FontWeight.w500)),
                selected: selected == c,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: Color(0xFFDCDCEC)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                onSelected: (_) => onSelected(c),
              ),
            ),
        ]),
      );
}

class _Step extends StatelessWidget {
  const _Step(this.number, this.title, this.text);
  final String number, title, text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [AppColors.primary, Color(0xFF9B8CFF)]),
              boxShadow: [BoxShadow(color: Color(0x596C5CE7), blurRadius: 14, offset: Offset(0, 6))],
            ),
            child: Text(number, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink)),
              Text(text, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            ]),
          ),
        ]),
      );
}
