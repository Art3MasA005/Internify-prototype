import 'package:flutter/material.dart';

import '../../core/errors.dart';

/// Shows a short message at the bottom of the screen.
void showToast(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), showCloseIcon: error));
}

/// Runs a service call and reports the outcome:
/// a business-rule failure ([AppException]) becomes an error toast, otherwise
/// [success] (if given) is shown. Returns true when the action worked.
bool runAction(BuildContext context, void Function() action, {String? success}) {
  try {
    action();
  } on AppException catch (e) {
    showToast(context, e.message, error: true);
    return false;
  }
  if (success != null) showToast(context, success);
  return true;
}

/// Yes/no confirmation dialog.
Future<bool> confirm(BuildContext context, {required String title, String confirmLabel = 'Confirm'}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(confirmLabel)),
      ],
    ),
  );
  return result ?? false;
}
