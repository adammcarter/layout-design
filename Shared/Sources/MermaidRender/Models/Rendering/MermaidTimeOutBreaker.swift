/// Stops drawing for a while after several renders within a few minutes left a page busy, so a
/// diagram of slow texts cannot leave a busy page process behind for each of them.
///
/// A busy page is a render that timed out, or whose page failed after it was given the text.
/// Only busy pages are counted, within a sliding window, so a picture or any other answer in
/// between leaves the count as it is. Once open, the breaker stays open for `coolOff`.
struct MermaidTimeOutBreaker {
  /// Busy pages within the window that open the breaker.
  let limit: Int
  /// How far back busy pages are counted.
  let window: Duration
  /// How long the breaker stays open.
  let coolOff: Duration
  private var busyPages: [Duration] = []
  private var closesAt: Duration?

  init(
    limit: Int,
    window: Duration,
    coolOff: Duration,
  ) {
    self.limit = limit
    self.window = window
    self.coolOff = coolOff
  }

  /// Whether a render asked for at `now` is refused.
  func isOpen(at now: Duration) -> Bool {
    guard let closesAt else {
      return false
    }

    return now < closesAt
  }

  /// Counts a render that ended at `now` and may have left its page busy, and opens the
  /// breaker when that makes `limit` within the window.
  mutating func recordBusyPage(at now: Duration) {
    busyPages.removeAll { time in
      now - time >= window
    }
    busyPages.append(now)
    if busyPages.count >= limit {
      closesAt = now + coolOff
    }
  }
}
