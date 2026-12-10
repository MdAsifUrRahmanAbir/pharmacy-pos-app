/// A business-rule violation with a ready-to-show message — e.g. "an
/// employee with this email already exists".
class AppFailure implements Exception {
  final String message;
  const AppFailure(this.message);

  @override
  String toString() => message;
}
