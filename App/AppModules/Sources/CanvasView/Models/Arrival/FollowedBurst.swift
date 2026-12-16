import CoreDiagram

/// The items a burst of changes from outside has the canvas follow: every change landing within
/// `window` of the one before adds what it follows to the burst's; one landing later starts a
/// new burst.
struct FollowedBurst {
  /// How soon after the change before a change counts in the same burst.
  static let window = Duration.seconds(3)

  /// What the burst's changes have the canvas follow.
  private(set) var items: Set<ItemIdentifier> = []

  /// When the burst's newest change landed, if any has.
  private var landed: ContinuousClock.Instant?

  /// Takes what a change landing at the time follows: with the burst's items when it lands
  /// within the window of the change before, else in place of them.
  mutating func land(
    _ followed: Set<ItemIdentifier>,
    at time: ContinuousClock.Instant,
  ) {
    if let landed, landed.duration(to: time) <= Self.window {
      items.formUnion(followed)
    } else {
      items = followed
    }
    landed = time
  }
}
