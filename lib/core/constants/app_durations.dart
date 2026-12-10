/// Animation timings — keep motion consistent and quick.
class AppDurations {
  AppDurations._();

  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 520);
  static const Duration stagger = Duration(milliseconds: 45);
  static const Duration flyToCart = Duration(milliseconds: 620);
  static const Duration splash = Duration(milliseconds: 1500);
  static const Duration chart = Duration(milliseconds: 700);
  static const Duration shimmer = Duration(milliseconds: 1300);

  /// Firestore writes resolve only when the server acknowledges them.
  /// Offline, they're applied to the local cache immediately and synced
  /// later — so we stop waiting after this long instead of hanging the UI.
  static const Duration offlineWriteTimeout = Duration(seconds: 5);

  /// How long the "Syncing…" pill waits for Firestore before hiding anyway
  /// (the sync itself carries on in the background).
  static const Duration syncTimeout = Duration(seconds: 60);

  /// How long "All changes synced" stays on screen.
  static const Duration syncedVisible = Duration(milliseconds: 2500);

  /// Online-only actions (create account, start trial…) give up after this.
  static const Duration serverWriteTimeout = Duration(seconds: 30);
}
