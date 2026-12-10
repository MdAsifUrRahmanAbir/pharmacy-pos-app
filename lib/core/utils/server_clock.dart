/// "Now" corrected by the server's clock, so a shop can't stretch its
/// subscription by changing the phone's date. The offset is measured on
/// startup (write a server timestamp, read it back) by the auth session.
class ServerClock {
  ServerClock._();

  /// server time − device time.
  static Duration offset = Duration.zero;

  static DateTime now() => DateTime.now().add(offset);

  /// Records the offset from a server timestamp read back right after it
  /// was written at [deviceTimeAtWrite].
  static void sync(DateTime serverTime, DateTime deviceTimeAtWrite) {
    offset = serverTime.difference(deviceTimeAtWrite);
  }
}
