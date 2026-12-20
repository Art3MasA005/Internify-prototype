import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/entities/job.dart';
import '../../domain/entities/job_application.dart';

/// Small rounded label.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.background = AppColors.primaryLight, this.foreground = AppColors.primary});

  final String text;
  final Color background, foreground;

  factory Pill.success(String text) => Pill(text, background: AppColors.successBg, foreground: AppColors.successFg);
  factory Pill.warning(String text) => Pill(text, background: AppColors.warningBg, foreground: AppColors.warningFg);
  factory Pill.danger(String text) => Pill(text, background: AppColors.dangerBg, foreground: AppColors.dangerFg);
  factory Pill.neutral(String text) => Pill(text, background: const Color(0xFFF1F1F6), foreground: AppColors.muted);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(color: foreground, fontSize: 12, fontWeight: FontWeight.w600)),
      );
}

/// Pill for an application's status.
class ApplicationStatusPill extends StatelessWidget {
  const ApplicationStatusPill(this.status, {super.key});
  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) => switch (status) {
        ApplicationStatus.accepted => Pill.success(status.label),
        ApplicationStatus.shortlisted => Pill.warning(status.label),
        ApplicationStatus.rejected => Pill.danger(status.label),
        ApplicationStatus.applied => Pill(status.label),
      };
}

/// Pill for a job post's status.
class JobStatusPill extends StatelessWidget {
  const JobStatusPill(this.status, {super.key});
  final JobStatus status;

  @override
  Widget build(BuildContext context) {
    final label = status.name[0].toUpperCase() + status.name.substring(1);
    return switch (status) {
      JobStatus.approved => Pill.success(label),
      JobStatus.pending => Pill.warning(label),
      JobStatus.rejected => Pill.danger(label),
      JobStatus.closed => Pill.neutral(label),
    };
  }
}

/// "85% match", coloured by how good the match is.
class MatchBadge extends StatelessWidget {
  const MatchBadge(this.score, {super.key});
  final int score;

  @override
  Widget build(BuildContext context) {
    final text = '$score% match';
    if (score >= 70) return Pill.success(text);
    if (score >= kMatchThreshold) return Pill.warning(text);
    return Pill.neutral(text);
  }
}

/// Outlined chip used for job details and skills. [highlight] = the student has this skill.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.highlight = false});

  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
        decoration: BoxDecoration(
          color: highlight ? AppColors.successBg : AppColors.background,
          border: Border.all(color: highlight ? const Color(0xFF9EE6D3) : AppColors.border),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text, style: TextStyle(fontSize: 12, color: highlight ? AppColors.successFg : AppColors.text)),
      );
}
