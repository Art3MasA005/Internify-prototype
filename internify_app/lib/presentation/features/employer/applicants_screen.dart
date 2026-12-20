import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/job.dart';
import '../../../domain/entities/job_application.dart';
import '../../../domain/entities/user.dart';
import '../../widgets/app_card.dart';
import '../../widgets/avatar.dart';
import '../../widgets/fade_in.dart';
import '../../widgets/feedback.dart';
import '../../widgets/live.dart';
import '../../widgets/pills.dart';
import '../../widgets/rating_dialog.dart';
import '../../widgets/section_widgets.dart';

/// Everyone who applied to one job. The owner can shortlist, accept, reject and rate.
class ApplicantsScreen extends StatelessWidget {
  const ApplicantsScreen(this.jobId, {super.key});
  final String jobId;

  @override
  Widget build(BuildContext context) => Live(
        builder: (context) {
          final viewer = app.repo.currentUser;
          final job = app.repo.jobById(jobId);
          final allowed = viewer != null && job != null && (viewer.isAdmin || viewer.id == job.employerId);
          if (!allowed) {
            return Scaffold(appBar: AppBar(title: const Text('Applicants')), body: const PageBody(children: [EmptyState('Not found.')]));
          }
          final applications = app.applications.forJob(jobId);

          return Scaffold(
            appBar: AppBar(title: const Text('Applicants')),
            body: PageBody(children: [
              Text(job.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.4, color: AppColors.ink)),
              Text('${applications.length} application${applications.length == 1 ? '' : 's'}', style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 14),
              if (applications.isEmpty) const EmptyState('No applications yet.', icon: Icons.people_outline_rounded),
              for (final (i, a) in applications.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FadeIn(index: i, child: _ApplicantCard(application: a, job: job, viewer: viewer)),
                ),
            ]),
          );
        },
      );
}

class _ApplicantCard extends StatelessWidget {
  const _ApplicantCard({required this.application, required this.job, required this.viewer});

  final JobApplication application;
  final Job job;
  final AppUser viewer;

  @override
  Widget build(BuildContext context) {
    final student = app.repo.userById(application.studentId)!;
    final profile = student.studentProfile;
    final rating = app.reviews.ratingFor(student.id);
    final isOwner = viewer.isEmployer;
    final status = application.status;
    final reviewed = app.reviews.hasReviewed(application.id, viewer.id);

    void decide(ApplicationStatus s) => runAction(context, () => app.applications.decide(application.id, s));

    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Avatar(name: student.name, id: student.id),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${student.name}${rating == null ? '' : '  ★ ${rating.averageText}'}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              Text('${profile.university} · ${profile.department} ${profile.year}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: [MatchBadge(app.recommendations.matchFor(student, job)), ApplicationStatusPill(status)]),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [for (final s in profile.skills) Tag(s, highlight: job.skills.contains(s))]),
        if (application.cover.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text('“${application.cover}”', style: const TextStyle(fontStyle: FontStyle.italic, color: AppColors.muted, height: 1.45)),
          ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          OutlinedButton.icon(
            onPressed: () => showToast(context, '${profile.hasResume ? profile.resume : 'No CV'} — the prototype stores only the CV file name.'),
            icon: const Icon(Icons.description_outlined, size: 18),
            label: const Text('CV'),
          ),
          if (isOwner && status == ApplicationStatus.applied)
            OutlinedButton(onPressed: () => decide(ApplicationStatus.shortlisted), child: const Text('Shortlist')),
          if (isOwner && application.isPending) ...[
            FilledButton(onPressed: () => decide(ApplicationStatus.accepted), child: const Text('Accept')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () => decide(ApplicationStatus.rejected),
              child: const Text('Reject'),
            ),
          ],
          if (isOwner && status == ApplicationStatus.accepted && !reviewed)
            FilledButton(
              onPressed: () => showRatingDialog(context, applicationId: application.id, toUserId: student.id),
              child: const Text('⭐ Rate student'),
            ),
          if (reviewed) const Text('✔ You rated this student', style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ]),
      ]),
    );
  }
}
