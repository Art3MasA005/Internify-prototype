/// A business-rule failure with a message that is safe to show to the user.
///
/// Services throw this; the UI catches it (see `runAction`) and shows a toast.
class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => message;
}
