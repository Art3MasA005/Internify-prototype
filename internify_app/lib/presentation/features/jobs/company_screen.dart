import 'package:flutter/material.dart';

import '../../../app/app_container.dart';
import '../../../core/theme/app_colors.dart';
import '../../widgets/avatar.dart';
import '../../widgets/live.dart';
import '../../widgets/reviews_list.dart';
import '../../widgets/section_widgets.dart';
import 'job_card.dart';

/// Public page of an employer: about, open positions and reviews.
class CompanyScreen extends StatelessWidget {
  const CompanyScreen(this.employerId, {super.key});
  final String employerId;

  @override
  Widget build(BuildContext context) => Live(
        builder: (context) {
          final employer = app.repo.userById(employerId);
          if (employer == null || !employer.isEmployer) {
            return Scaffold(appBar: AppBar(title: const Text('Company')), body: const PageBody(children: [EmptyState('Company not found.')]));
          }
          final profile = employer.employerProfile;
          final rating = app.reviews.ratingFor(employerId);
          final jobs = app.jobs.openJobsOf(employerId);

          return Scaffold(
            appBar: AppBar(title: Text(employer.name)),
            body: PageBody(children: [
              Row(children: [
                Avatar(name: employer.name, id: employer.id, size: 62),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(employer.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.4, color: AppColors.ink)),
                    Text(
                      '${employer.verified ? '✔ Verified employer' : 'Unverified'} · 📍 ${profile.location}',
                      style: const TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                    if (profile.website.isNotEmpty) Text(profile.website, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    if (rating != null)
                      Text('★ ${rating.averageText} (${rating.count})', style: const TextStyle(color: AppColors.star, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ]),
              const SizedBox(height: 14),
              Text(profile.about, style: const TextStyle(height: 1.55)),
              SectionHeader('Open positions', count: jobs.length),
              if (jobs.isEmpty) const EmptyState('No open positions right now.'),
              for (final job in jobs) Padding(padding: const EdgeInsets.only(bottom: 12), child: JobCard(job)),
              const SectionHeader('Student reviews'),
              ReviewsList(employerId),
            ]),
          );
        },
      );
}
