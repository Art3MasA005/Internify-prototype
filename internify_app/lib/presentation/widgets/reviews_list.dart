import 'package:flutter/material.dart';

import '../../app/app_container.dart';
import '../../core/formatters.dart';
import '../../core/theme/app_colors.dart';

/// Reviews a user has received.
class ReviewsList extends StatelessWidget {
  const ReviewsList(this.userId, {super.key});
  final String userId;

  @override
  Widget build(BuildContext context) {
    final reviews = app.reviews.reviewsFor(userId);
    if (reviews.isEmpty) return const Text('No reviews yet.', style: TextStyle(color: AppColors.muted, fontSize: 13));
    return Column(children: [
      for (final r in reviews)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text.rich(TextSpan(children: [
              TextSpan(text: starsText(r.stars), style: const TextStyle(color: AppColors.star, fontWeight: FontWeight.w600)),
              TextSpan(text: '  ${app.repo.userById(r.fromId)?.name ?? 'User'}', style: const TextStyle(fontWeight: FontWeight.w600)),
              TextSpan(text: ' · ${formatDate(r.createdAt)}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ])),
            if (r.comment.isNotEmpty) Text(r.comment, style: const TextStyle(color: AppColors.muted)),
          ]),
        ),
    ]);
  }
}
