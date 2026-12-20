import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/job.dart';
import '../../../domain/entities/job_application.dart';
import '../../shell/navigation.dart';
import '../../widgets/app_card.dart';
import '../../widgets/fade_in.dart';
import '../../widgets/feedback.dart';
import '../../widgets/live.dart';
import '../../widgets/pills.dart';
import '../../widgets/section_widgets.dart';
import '../../widgets/verify_banner.dart';
import '../jobs/job_detail_screen.dart';
import 'applicants_screen.dart';
import 'post_job_screen.dart';

/// Employer home: statistics and the list of their posts.
class EmployerDashboard extends StatelessWidget {
  const EmployerDashboard({super.key});

  @override
  Widget build(BuildContext context) => Live(
        builder: (context) {
          final employer = app.repo.currentUser!;
          final jobs = app.jobs.postsOf(employer.id);
          final applications = app.applications.forEmployer(employer.id);
          int liveCount(JobStatus s) => jobs.where((j) => j.status == s).length;

          return PageBody(children: [
            Text(employer.name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -.5, color: AppColors.ink)),
            const Text('Dashboard', style: TextStyle(color: AppColors.muted, fontSize: 13)),
            VerifyEmailBanner(employer),
            if (!employer.verified)
              const InfoBanner(warning: true, child: Text('Your company is awaiting admin verification. Your posts will go live once verified and approved.')),
            const SizedBox(height: 10),
            StatGrid([
              (liveCount(JobStatus.approved), 'Live posts'),
              (liveCount(JobStatus.pending), 'Pending approval'),
              (applications.length, 'Total applications'),
              (applications.where((a) => a.status == ApplicationStatus.applied).length, 'New (unreviewed)'),
            ]),
            const SectionHeader('My posts'),
            if (jobs.isEmpty) const EmptyState('No posts yet. Open the Post tab to create one.', icon: Icons.post_add_rounded),
            for (final (i, job) in jobs.indexed) Padding(padding: const EdgeInsets.only(bottom: 12), child: FadeIn(index: i, child: _PostTile(job))),
          ]);
        },
      );
}

class _PostTile extends StatelessWidget {
  const _PostTile(this.job);
  final Job job;

  @override
  Widget build(BuildContext context) {
    final count = app.applications.forJob(job.id).length;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: () => pushScreen(context, JobDetailScreen(job.id)),
          child: Row(children: [
            Expanded(child: Text(job.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: AppColors.ink))),
            JobStatusPill(job.status),
          ]),
        ),
        const SizedBox(height: 4),
        Text(
          '${job.type} · $count applicant${count == 1 ? '' : 's'} · Deadline ${formatDate(job.deadline)}${job.isExpired ? ' (expired)' : ''}',
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 4, children: [
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 16)),
            onPressed: () => pushScreen(context, ApplicantsScreen(job.id)),
            child: const Text('Applicants'),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
            onPressed: () => pushScreen(context, PostJobScreen(jobId: job.id)),
            child: const Text('Edit'),
          ),
          if (job.status == JobStatus.approved)
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
              onPressed: () => runAction(context, () => app.jobs.close(job.id)),
              child: const Text('Close'),
            ),
          if (job.status == JobStatus.closed)
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
              onPressed: () => runAction(context, () => app.jobs.reopen(job.id)),
              child: const Text('Reopen'),
            ),
        ]),
      ]),
    );
  }
}
