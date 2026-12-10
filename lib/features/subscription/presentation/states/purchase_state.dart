enum PurchaseFlow { idle, buying, restoring, pending, verifying, success, cancelled, error }

/// Where the Google Play purchase flow is, plus a message for a snackbar.
class PurchaseState {
  final PurchaseFlow flow;
  final String? message;

  const PurchaseState({this.flow = PurchaseFlow.idle, this.message});

  bool get busy => flow == PurchaseFlow.buying || flow == PurchaseFlow.verifying;
}
