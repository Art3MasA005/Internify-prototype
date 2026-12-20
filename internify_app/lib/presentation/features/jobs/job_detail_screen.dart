import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/constants.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/job.dart';
import '../../../domain/entities/user.dart';
import '../../shell/navigation.dart';
import '../../widgets/app_card.dart';
import '../../widgets/avatar.dart';
import '../../widgets/feedback.dart';
import '../../widgets/live.dart';
import '../../widgets/pills.dart';
import '../../widgets/section_widgets.dart';
import '../auth/login_screen.dart';
import '../employer/applicants_screen.dart';
import '../employer/post_job_screen.dart';
import 'company_screen.dart';

/// Full details of one job, with the apply form (students) or management actions (owner / admin).
class JobDetailScreen extends StatefulWidget {
  const JobDetailScreen(this.jobId, {super.key});
  final String jobId;

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  final cover = TextEditingController();

  @override
  void dispose() {
    cover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Live(
        builder: (context) {
          final job = app.repo.jobById(widget.jobId);
          final viewer = app.repo.currentUser;
          if (job == null || !app.jobs.canView(job, viewer)) {
            return Scaffold(
              appBar: AppBar(title: const Text('Opportunity')),
              body: const PageBody(children: [EmptyState('This opportunity is not available.')]),
            );
          }
          final employer = app.repo.userById(job.employerId)!;
          final rating = app.reviews.ratingFor(employer.id);

          return Scaffold(
            appBar: AppBar(title: const Text('Opportunity')),
            body: PageBody(children: [
              Row(children: [
                Avatar(name: employer.name, id: employer.id, size: 58),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(job.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.4, height: 1.2, color: AppColors.ink)),
                    InkWell(
                      onTap: () => pushScreen(context, CompanyScreen(employer.id)),
                      child: Text(employer.name, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
                    ),
                    Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      employer.verified
                          ? const Text('✔ Verified', style: TextStyle(color: AppColors.successFg, fontWeight: FontWeight.w600, fontSize: 12))
                          : Pill.warning('Unverified'),
                      if (rating != null) Text('★ ${rating.averageText} (${rating.count})', style: const TextStyle(color: AppColors.star, fontWeight: FontWeight.w600)),
                    ]),
                  ]),
                ),
              ]),
              if (job.status != JobStatus.approved)
                Padding(padding: const EdgeInsets.only(top: 12), child: Align(alignment: Alignment.centerLeft, child: JobStatusPill(job.status))),
              if (job.status == JobStatus.approved && job.isExpired)
                Padding(padding: const EdgeInsets.only(top: 12), child: Align(alignment: Alignment.centerLeft, child: Pill.warning('Deadline passed'))),
              const SizedBox(height: 16),
              _Facts(job),
              const SectionHeader('About the role'),
              Text(job.description, style: const TextStyle(height: 1.55)),
              const SectionHeader('Required skills'),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final s in job.skills)
                  Tag(s, highlight: viewer != null && viewer.isStudent && viewer.studentProfile.skills.contains(s)),
              ]),
              const SectionHeader('About the company'),
              Text(employer.employerProfile.about, style: const TextStyle(height: 1.55)),
              const SizedBox(height: 20),
              _Actions(job: job, viewer: viewer, cover: cover),
              const SizedBox(height: 16),
              _ReportNotice(job.id),
            ]),
          );
        },
      );
}

class _Facts extends StatelessWidget {
  const _Facts(this.job);
  final Job job;

  @override
  Widget build(BuildContext context) {
    final facts = [
      ('Type', job.type), ('Category', job.category), ('Location', job.location),
      ('Stipend / Salary', job.stipend), ('Duration', job.duration), ('Deadline', formatDate(job.deadline)),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.5,
      children: [
        for (final (label, value) in facts)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: AppColors.surface, border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5), overflow: TextOverflow.ellipsis),
            ]),
          ),
      ],
    );
  }
}

/// Buttons / form at the bottom of the page: depends on who is looking.
class _Actions extends StatelessWidget {
  const _Actions({required this.job, required this.viewer, required this.cover});

  final Job job;
  final AppUser? viewer;
  final TextEditingController cover;

  @override
  Widget build(BuildContext context) {
    final user = viewer;
    if (user == null) {
      return FilledButton(onPressed: () => pushScreen(context, const LoginScreen()), child: const Text('Log in to apply'));
    }
    if (user.isStudent) return _StudentApply(job: job, student: user, cover: cover);
    if (user.id == job.employerId) return _OwnerActions(job);
    if (user.isAdmin && job.status == JobStatus.pending) return _AdminActions(job.id);
    return const SizedBox.shrink();
  }
}

class _StudentApply extends StatelessWidget {
  const _StudentApply({required this.job, required this.student, required this.cover});

  final Job job;
  final AppUser student;
  final TextEditingController cover;

  @override
  Widget build(BuildContext context) {
    final existing = app.applications.find(job.id, student.id);
    if (existing != null) {
      return AppCard(
        child: Column(children: [
          Text('You applied on ${formatDate(existing.createdAt)}'),
          const SizedBox(height: 8),
          ApplicationStatusPill(existing.status),
        ]),
      );
    }
    if (!job.isOpen) {
      return EmptyState(job.isExpired ? 'The application deadline has passed.' : 'This post is not open for applications.');
    }
    final resume = student.studentProfile.resume;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(12),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(14)),
        child: Text(
          '${app.recommendations.matchFor(student, job)}% match with your profile',
          style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
        ),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: cover,
        maxLines: 5,
        decoration: const InputDecoration(labelText: 'Cover letter (optional)', hintText: 'Why are you a good fit?', alignLabelWithHint: true),
      ),
      const SizedBox(height: 6),
      Text(
        'Your CV ${resume.isEmpty ? 'is not uploaded yet' : resume} will be shared with the employer.',
        style: const TextStyle(color: AppColors.muted, fontSize: 12),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () => runAction(context, () => app.applications.apply(job.id, cover.text), success: 'Application submitted successfully!'),
        child: const Text('Submit Application'),
      ),
    ]);
  }
}

class _OwnerActions extends StatelessWidget {
  const _OwnerActions(this.job);
  final Job job;

  @override
  Widget build(BuildContext context) {
    final count = app.applications.forJob(job.id).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FilledButton(onPressed: () => pushScreen(context, ApplicantsScreen(job.id)), child: Text('View applicants ($count)')),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: () => pushScreen(context, PostJobScreen(jobId: job.id)), child: const Text('Edit post')),
    ]);
  }
}

class _AdminActions extends StatelessWidget {
  const _AdminActions(this.jobId);
  final String jobId;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        FilledButton(onPressed: () => runAction(context, () => app.admin.approveJob(jobId), success: 'Post approved.'), child: const Text('Approve post')),
        const SizedBox(height: 8),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => runAction(context, () => app.admin.rejectJob(jobId), success: 'Post rejected.'),
          child: const Text('Reject post'),
        ),
      ]);
}

class _ReportNotice extends StatelessWidget {
  const _ReportNotice(this.jobId);
  final String jobId;

  Future<void> _report(BuildContext context) async {
    if (app.repo.currentUser == null) {
      showToast(context, 'Please log in to report a post.');
      pushScreen(context, const LoginScreen());
      return;
    }
    await showDialog<void>(context: context, builder: (_) => _ReportDialog(jobId: jobId, screenContext: context));
  }

  @override
  Widget build(BuildContext context) => InfoBanner(
        warning: true,
        child: Text.rich(TextSpan(style: const TextStyle(fontSize: 13), children: [
          const TextSpan(text: '⚠ Internify employers will never ask you for an application fee.  '),
          WidgetSpan(
            child: InkWell(
              onTap: () => _report(context),
              child: const Text('Report this post', style: TextStyle(color: AppColors.primary, fontSize: 13, decoration: TextDecoration.underline)),
            ),
          ),
        ])),
      );
}

class _ReportDialog extends StatefulWidget {
  const _ReportDialog({required this.jobId, required this.screenContext});
  final String jobId;
  final BuildContext screenContext;

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  String reason = kReportReasons.first;
  final note = TextEditingController();

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  void _send() {
    final ok = runAction(
      widget.screenContext,
      () => app.jobs.report(widget.jobId, reason, note.text),
      success: 'Thanks. Our admin team will review this post.',
    );
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Report this post'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            initialValue: reason,
            isExpanded: true,
            items: [for (final r in kReportReasons) DropdownMenuItem(value: r, child: Text(r, overflow: TextOverflow.ellipsis))],
            onChanged: (v) => setState(() => reason = v ?? reason),
          ),
          const SizedBox(height: 10),
          TextField(controller: note, maxLines: 3, decoration: const InputDecoration(hintText: 'Details (optional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.danger), onPressed: _send, child: const Text('Send report')),
        ],
      );
}
