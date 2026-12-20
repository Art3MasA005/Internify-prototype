import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/constants.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/job.dart';
import '../../../domain/entities/job_application.dart';
import '../../../domain/entities/user.dart';
import '../../shell/navigation.dart';
import '../../widgets/app_card.dart';
import '../../widgets/feedback.dart';
import '../../widgets/live.dart';
import '../../widgets/pills.dart';
import '../../widgets/section_widgets.dart';
import '../jobs/job_detail_screen.dart';

/// Admin panel: analytics, reports, employer verification, post approval and user management.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) => Live(
        builder: (context) {
          final data = app.repo.data;
          final students = data.users.where((u) => u.isStudent).length;
          final employers = data.users.where((u) => u.isEmployer).length;
          final openJobs = app.jobs.openJobs;
          final reports = app.admin.openReports;
          final unverified = app.admin.unverifiedEmployers;
          final pending = app.admin.pendingJobs;
          int withStatus(ApplicationStatus s) => data.applications.where((a) => a.status == s).length;

          return PageBody(children: [
            const PageTitle('Admin Panel', subtitle: 'Moderate the platform'),
            StatGrid([(students, 'Students'), (employers, 'Employers'), (openJobs.length, 'Live posts'), (data.applications.length, 'Applications')]),
            const SectionHeader('Platform analytics'),
            _Panel('Applications by status', BarList([for (final s in ApplicationStatus.values) (s.label, withStatus(s))])),
            _Panel('Live posts by category', BarList([for (final c in kCategories) (c, openJobs.where((j) => j.category == c).length)])),
            _Panel('Users & activity', BarList([('Students', students), ('Employers', employers), ('Reviews', data.reviews.length), ('Messages sent', data.outbox.length)])),
            SectionHeader('Reported posts', count: reports.length),
            if (reports.isEmpty) const EmptyState('No open reports.', icon: Icons.flag_outlined),
            for (final r in reports)
              _Row(
                title: _JobLink(app.repo.jobById(r.jobId)),
                subtitle: '${r.reason}${r.note.isEmpty ? '' : ' — ${r.note}'} · by ${app.repo.userById(r.reporterId)?.name ?? ''}',
                actions: [
                  _Action('Remove post', danger: true, onTap: () => runAction(context, () => app.admin.removeReportedPost(r.id))),
                  _Action('Dismiss', ghost: true, onTap: () => runAction(context, () => app.admin.dismissReport(r.id))),
                ],
              ),
            SectionHeader('Employer verification', count: unverified.length),
            if (unverified.isEmpty) const EmptyState('No pending employers.', icon: Icons.verified_outlined),
            for (final e in unverified)
              _Row(
                title: Text(e.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                subtitle: '${e.email} · ${e.employerProfile.website}',
                actions: [_Action('Verify', onTap: () => runAction(context, () => app.admin.verifyEmployer(e.id)))],
              ),
            SectionHeader('Posts awaiting approval', count: pending.length),
            if (pending.isEmpty) const EmptyState('No pending posts.', icon: Icons.fact_check_outlined),
            for (final j in pending)
              _Row(
                title: _JobLink(j),
                subtitle: '${app.repo.userById(j.employerId)!.name} ${app.repo.userById(j.employerId)!.verified ? '✔' : '(unverified)'} · ${j.category}',
                actions: [
                  _Action('Approve', onTap: () => runAction(context, () => app.admin.approveJob(j.id))),
                  _Action('Reject', danger: true, onTap: () => runAction(context, () => app.admin.rejectJob(j.id))),
                ],
              ),
            const SectionHeader('All posts'),
            for (final j in app.admin.allJobsNewestFirst)
              _Row(
                title: Row(children: [Expanded(child: _JobLink(j)), JobStatusPill(j.status)]),
                subtitle: '${app.repo.userById(j.employerId)!.name} · Deadline ${formatDate(j.deadline)}',
                actions: [
                  if (j.status == JobStatus.approved) _Action('Take down', danger: true, onTap: () => runAction(context, () => app.admin.rejectJob(j.id))),
                ],
              ),
            const SectionHeader('All users'),
            for (final u in app.admin.manageableUsers)
              _Row(
                title: Row(children: [
                  Expanded(child: Text(u.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15))),
                  _userPill(u),
                ]),
                subtitle: '${u.email} · ${u.role.name}',
                actions: [
                  _Action(u.suspended ? 'Reactivate' : 'Suspend', ghost: true, onTap: () => runAction(context, () => app.admin.toggleSuspend(u.id))),
                ],
              ),
          ]);
        },
      );

  static Widget _userPill(AppUser u) {
    if (u.suspended) return Pill.danger('suspended');
    return u.verified ? Pill.success('active') : Pill.warning('unverified');
  }
}

/// Card with a title and some content (used for the analytics charts).
class _Panel extends StatelessWidget {
  const _Panel(this.title, this.child);
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            const SizedBox(height: 8),
            child,
          ]),
        ),
      );
}

class _Action {
  const _Action(this.label, {required this.onTap, this.danger = false, this.ghost = false});
  final String label;
  final VoidCallback onTap;
  final bool danger, ghost;
}

/// One moderation item: title, details and action buttons.
class _Row extends StatelessWidget {
  const _Row({required this.title, required this.subtitle, required this.actions});
  final Widget title;
  final String subtitle;
  final List<_Action> actions;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            title,
            Padding(padding: const EdgeInsets.only(top: 2), child: Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12))),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 4, children: [for (final a in actions) _button(a)]),
            ],
          ]),
        ),
      );

  Widget _button(_Action a) {
    const size = Size(0, 36);
    const padding = EdgeInsets.symmetric(horizontal: 14);
    if (a.ghost) return OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: size, padding: padding), onPressed: a.onTap, child: Text(a.label));
    return FilledButton(
      style: FilledButton.styleFrom(minimumSize: size, padding: padding, backgroundColor: a.danger ? AppColors.danger : AppColors.primary),
      onPressed: a.onTap,
      child: Text(a.label),
    );
  }
}

class _JobLink extends StatelessWidget {
  const _JobLink(this.job);
  final Job? job;

  @override
  Widget build(BuildContext context) {
    final j = job;
    if (j == null) return const Text('Deleted post');
    return InkWell(
      onTap: () => pushScreen(context, JobDetailScreen(j.id)),
      child: Text(j.title, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 15)),
    );
  }
}
