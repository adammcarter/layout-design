/// The clock a change's motion plays by on screen. Each frame shows the motion at the time that
/// frame is shown less the time the frame showing its start was shown, held between 0 and its
/// duration: a frame that comes late shows the motion where it should be by then, never slower.
public struct MotionClock: Equatable, Sendable {
  /// How long the motion lasts, in seconds.
  public let duration: Double

  /// When the frame showing the motion's start was shown, in the display's seconds.
  public let start: Double

  /// A clock for a motion of the duration whose start was shown at the time given.
  public init(
    lasting duration: Double,
    from start: Double,
  ) {
    self.duration = duration
    self.start = start
  }

  /// The seconds of the motion a frame shown at the time shows: none before the start, the
  /// whole duration past its end.
  public func seconds(at time: Double) -> Double {
    min(max(time - start, 0), duration)
  }

  /// Whether a frame shown at the time shows the motion's end, so the motion has ended; a motion
  /// of no length has ended at once.
  public func hasEnded(at time: Double) -> Bool {
    seconds(at: time) >= duration
  }
}
