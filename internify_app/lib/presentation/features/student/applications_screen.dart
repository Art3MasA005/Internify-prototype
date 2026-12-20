import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/job_application.dart';
import '../../shell/navigation.dart';
import '../../widgets/app_card.dart';
import '../../widgets/avatar.dart';
import '../../widgets/fade_in.dart';
import '../../widgets/feedback.dart';
import '../../widgets/live.dart';
import '../../widgets/pills.dart';
import '../../widgets/rating_dialog.dart';
import '../../widgets/section_widgets.dart';
import '../jobs/job_detail_screen.dart';

/// "My Applications": every application with a progress tracker.
class ApplicationsScreen extends StatelessWidget {
  const ApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context) => Live(
        builder: (context) {
          final student = app.repo.currentUser!;
          final applications = app.applications.forStudent(student.id);
          return PageBody(children: [
            const PageTitle('My Applications', subtitle: 'Track every application in one place'),
            if (applications.isEmpty) const EmptyState('You have not applied yet. Open the Browse tab to find opportunities.', icon: Icons.assignment_outlined),
            for (final (i, a) in applications.indexed)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: FadeIn(index: i, child: _ApplicationCard(a))),
          ]);
        },
      );
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard(this.application);
  final JobApplication application;

  Future<void> _withdraw(BuildContext context) async {
    final yes = await confirm(context, title: 'Withdraw this application?', confirmLabel: 'Withdraw');
    if (yes && context.mounted) {
      runAction(context, () => app.applications.withdraw(application.id), success: 'Application withdrawn.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = app.repo.jobById(application.jobId)!;
    final employer = app.repo.userById(job.employerId)!;
    final studentId = app.repo.currentUser!.id;
    final reviewed = app.reviews.hasReviewed(application.id, studentId);
    final status = application.status;

    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: () => pushScreen(context, JobDetailScreen(job.id)),
          child: Row(children: [
            Avatar(name: employer.name, id: employer.id),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(job.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: AppColors.ink)),
                Text('${employer.name} · Applied ${formatDate(application.createdAt)}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ]),
            ),
            ApplicationStatusPill(status),
          ]),
        ),
        const SizedBox(height: 14),
        if (status == ApplicationStatus.rejected)
          const Text('Unfortunately the employer did not move forward this time. Keep applying!', style: TextStyle(color: AppColors.muted, fontSize: 13))
        else
          _ProgressTracker(status),
        const SizedBox(height: 10),
        Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          if (application.isPending) OutlinedButton(onPressed: () => _withdraw(context), child: const Text('Withdraw')),
          if (status == ApplicationStatus.accepted && !reviewed)
            FilledButton(
              onPressed: () => showRatingDialog(context, applicationId: application.id, toUserId: employer.id),
              child: const Text('⭐ Rate employer'),
            ),
          if (reviewed) const Text('✔ You rated this employer', style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ]),
      ]),
    );
  }
}

/// Applied → Shortlisted → Accepted.
class _ProgressTracker extends StatelessWidget {
  const _ProgressTracker(this.status);
  final ApplicationStatus status;

  static const steps = [ApplicationStatus.applied, ApplicationStatus.shortlisted, ApplicationStatus.accepted];

  @override
  Widget build(BuildContext context) {
    final reached = steps.indexOf(status);
    return Row(children: [
      for (final (i, step) in steps.indexed)
        Expanded(
          child: Container(
            margin: EdgeInsets.only(right: i < steps.length - 1 ? 6 : 0),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(color: i <= reached ? AppColors.primaryLight : AppColors.background, borderRadius: BorderRadius.circular(10)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              CircleAvatar(
                radius: 10,
                backgroundColor: i <= reached ? AppColors.primary : const Color(0xFFDCDCE8),
                child: (i < reached || status == ApplicationStatus.accepted)
                    ? const Icon(Icons.check, size: 12, color: Colors.white)
                    : Text('${i + 1}', style: const TextStyle(fontSize: 11, color: Colors.white)),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  step.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, fontWeight: i <= reached ? FontWeight.w600 : FontWeight.w400, color: i <= reached ? AppColors.primary : AppColors.muted),
                ),
              ),
            ]),
          ),
        ),
    ]);
  }
}
