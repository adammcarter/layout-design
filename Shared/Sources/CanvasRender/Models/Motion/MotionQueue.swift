/// The changes to a canvas's scene in the order they play: at most one playing and one waiting.
/// A change that lands while nothing plays plays at once. One that lands while another plays
/// waits until that one has played out to its end; a newer one landing then takes the waiting
/// one's place, folded together with it, so the two play as one motion and neither is skipped.
public struct MotionQueue<Change: Sendable>: Sendable {
  /// The change playing now, if any.
  public private(set) var playing: Change?

  /// The change that plays once the one playing ends, if any: every change that landed since,
  /// folded into one.
  public private(set) var waiting: Change?

  /// A queue with nothing playing and nothing waiting.
  public init() {}

  /// Whether nothing plays, and so nothing waits.
  public var isEmpty: Bool {
    playing == nil
  }

  /// A change lands. With nothing playing it plays at once, and is given back to be played.
  /// Otherwise it waits: `fold` makes one change of the one waiting, the older, and this one,
  /// the newer; nothing is given back.
  public mutating func land(
    _ change: Change,
    folding fold: (Change, Change) -> Change,
  ) -> Change? {
    guard playing != nil else {
      playing = change
      return change
    }

    waiting = waiting.map { older in
      fold(older, change)
    } ?? change
    return nil
  }

  /// The change playing has played out to its end. The one waiting, if any, plays now and is
  /// given back to be played.
  public mutating func finish() -> Change? {
    playing = waiting
    waiting = nil
    return playing
  }

  /// Lets go of the change playing and the one waiting, as a scene of the person's own does.
  public mutating func clear() {
    playing = nil
    waiting = nil
  }
}
