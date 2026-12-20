import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/job_application.dart';
import '../../../domain/entities/user.dart';
import '../../widgets/fade_in.dart';
import '../../widgets/live.dart';
import '../../widgets/section_widgets.dart';
import '../../widgets/verify_banner.dart';
import '../jobs/job_card.dart';

/// Student home: greeting, statistics and recommended internships.
class StudentDashboard extends StatelessWidget {
  const StudentDashboard({super.key, required this.onBrowse});

  /// Switch to the Browse tab.
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) => Live(
        builder: (context) {
          final student = app.repo.currentUser!;
          final profile = student.studentProfile;
          final applications = app.applications.forStudent(student.id);
          final recommendations = app.recommendations.forStudent(student);
          int countWith(ApplicationStatus s) => applications.where((a) => a.status == s).length;

          return PageBody(children: [
            Text('Hi, ${student.firstName} 👋', style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w700, letterSpacing: -.6, color: AppColors.ink)),
            const Text('Here is what is happening with your applications.', style: TextStyle(color: AppColors.muted, fontSize: 13)),
            VerifyEmailBanner(student),
            const SizedBox(height: 10),
            StatGrid([
              (recommendations.length, 'Recommended for you'),
              (applications.length, 'Applications sent'),
              (countWith(ApplicationStatus.shortlisted), 'Shortlisted'),
              (countWith(ApplicationStatus.accepted), 'Accepted'),
            ]),
            if (profile.completedSections < StudentProfile.totalSections) _CompletenessBanner(profile),
            const SectionHeader('Recommended for you'),
            Text(
              'Based on your skills (${profile.skills.isEmpty ? 'none yet' : profile.skills.join(', ')}), interests and preferred location.',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            if (recommendations.isEmpty) const EmptyState('Add skills to your profile to see recommendations.', icon: Icons.auto_awesome_outlined),
            for (final (i, r) in recommendations.indexed)
              Padding(padding: const EdgeInsets.only(bottom: 14), child: FadeIn(index: i, child: JobCard(r.job, matchScore: r.score))),
            Center(child: TextButton(onPressed: onBrowse, child: const Text('Browse all opportunities →'))),
          ]);
        },
      );
}

class _CompletenessBanner extends StatelessWidget {
  const _CompletenessBanner(this.profile);
  final StudentProfile profile;

  @override
  Widget build(BuildContext context) {
    final percent = (profile.completedSections / StudentProfile.totalSections * 100).round();
    return InfoBanner(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Your profile is $percent% complete. Open the Profile tab to complete it and get better matches.'),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: percent / 100, minHeight: 8, backgroundColor: Colors.white, color: AppColors.primary),
        ),
      ]),
    );
  }
}
