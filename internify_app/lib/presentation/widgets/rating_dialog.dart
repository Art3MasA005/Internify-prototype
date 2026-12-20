import 'package:flutter/material.dart';

import '../../app/app_container.dart';
import '../../core/theme/app_colors.dart';
import 'feedback.dart';

/// 1–5 star rating dialog. Students use it to rate employers and employers to rate students.
Future<void> showRatingDialog(BuildContext context, {required String applicationId, required String toUserId}) {
  final target = app.repo.userById(toUserId)!;
  return showDialog<void>(
    context: context,
    builder: (_) => _RatingDialog(applicationId: applicationId, toUserId: toUserId, targetName: target.name, screenContext: context),
  );
}

class _RatingDialog extends StatefulWidget {
  const _RatingDialog({required this.applicationId, required this.toUserId, required this.targetName, required this.screenContext});

  final String applicationId, toUserId, targetName;

  /// Context of the screen that opened the dialog (used for the toast after closing).
  final BuildContext screenContext;

  @override
  State<_RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<_RatingDialog> {
  int stars = 0;
  final comment = TextEditingController();

  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  void _submit() {
    final ok = runAction(
      widget.screenContext,
      () => app.reviews.rate(applicationId: widget.applicationId, toId: widget.toUserId, stars: stars, comment: comment.text),
      success: 'Thanks for your rating!',
    );
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Rate ${widget.targetName}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var n = 1; n <= 5; n++)
              IconButton(
                onPressed: () => setState(() => stars = n),
                icon: Icon(Icons.star_rounded, size: 36, color: n <= stars ? AppColors.star : const Color(0xFFDCDCE8)),
              ),
          ]),
          TextField(controller: comment, maxLines: 3, decoration: const InputDecoration(hintText: 'Share your experience (optional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: _submit, child: const Text('Submit rating')),
        ],
      );
}
