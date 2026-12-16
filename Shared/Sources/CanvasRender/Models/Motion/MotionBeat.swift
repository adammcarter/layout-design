/// One stretch of a motion's timeline: when it starts, in seconds from the motion's start, how
/// long it lasts and the curve it eases by. An empty beat lasts no time.
struct MotionBeat: Sendable {
  let start: Double
  let length: Double
  let curve: TimingCurve

  /// When the beat ends, which is when the next one starts.
  var end: Double {
    start + length
  }

  /// A beat lasting the length from the start, or no time at all when it has nothing to move.
  init(
    from start: Double,
    lasting length: Double,
    easing curve: TimingCurve,
    isEmpty: Bool,
  ) {
    self.start = start
    self.length = isEmpty ? 0 : length
    self.curve = curve
  }

  /// How far along the beat is at the seconds, eased: 0 up to its start, 1 from its end.
  func progress(at seconds: Double) -> Double {
    guard length > 0 else {
      return seconds < start ? 0 : 1
    }

    return curve.value(at: (seconds - start) / length)
  }
}
