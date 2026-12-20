import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/job.dart';
import '../../shell/navigation.dart';
import '../../widgets/app_card.dart';
import '../../widgets/avatar.dart';
import '../../widgets/pills.dart';
import 'job_detail_screen.dart';

/// A job in a list: company, title, tags, pay and deadline. Tap to open the detail page.
class JobCard extends StatelessWidget {
  const JobCard(this.job, {super.key, this.matchScore});

  final Job job;

  /// Shown as a badge when the viewer is a student with a profile.
  final int? matchScore;

  @override
  Widget build(BuildContext context) {
    final employer = app.repo.userById(job.employerId);
    final company = employer?.name ?? 'Company';
    final rating = app.reviews.ratingFor(job.employerId);

    return AppCard(
      onTap: () => pushScreen(context, JobDetailScreen(job.id)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Avatar(name: company, id: job.employerId),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(job.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.ink, height: 1.25)),
              const SizedBox(height: 2),
              Text(
                rating == null ? company : '$company · ★ ${rating.averageText}',
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ]),
          ),
          if (matchScore != null) MatchBadge(matchScore!),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 6, runSpacing: 6, children: [
          Tag(job.type),
          Tag('📍 ${job.location}'),
          Tag(job.category),
          for (final s in job.skills.take(3)) Tag(s),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(job.stipend, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
              Text('Apply by ${formatDate(job.deadline)}', style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
            ]),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 18)),
            onPressed: () => pushScreen(context, JobDetailScreen(job.id)),
            child: const Text('Apply Now'),
          ),
        ]),
      ]),
    );
  }
}
