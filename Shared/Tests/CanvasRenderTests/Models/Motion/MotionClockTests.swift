import CanvasRender
import Testing

/// A change's motion on screen is shown at each frame's target time less the time its start was
/// shown, held between 0 and its duration: never slower than time, however late a frame comes.
struct MotionClockTests {
  /// A frame's target time, from the start, and the seconds of the motion it shows.
  struct Frame: Sendable, CustomTestStringConvertible {
    let target: Double
    let seconds: Double

    var testDescription: String {
      "\(target) s after the start shows \(seconds) s"
    }
  }

  @Test(arguments: [
    // A first frame whose target is the start itself.
    Frame(target: 0, seconds: 0),
    // One frame along, at 60 and at 120 frames a second.
    Frame(target: 1.0 / 60, seconds: 1.0 / 60),
    Frame(target: 1.0 / 120, seconds: 1.0 / 120),
    // A frame after a gap of several.
    Frame(target: 5.0 / 60, seconds: 5.0 / 60),
    // A target before the start.
    Frame(target: -1.0 / 60, seconds: 0),
    // Exactly the duration, and far past it.
    Frame(target: 0.5, seconds: 0.5),
    Frame(target: 900, seconds: 0.5),
  ])
  func `each frame shows the motion at its target time less the start, held to the motion`(
    frame: Frame,
  ) {
    let clock = MotionClock(lasting: 0.5, from: 100)

    #expect(abs(clock.seconds(at: 100 + frame.target) - frame.seconds) < 0.000_000_001)
  }

  @Test(arguments: [
    (-1.0 / 60, false),
    (0, false),
    (1.0 / 60, false),
    (0.5 - 1.0 / 120, false),
    (0.5, true),
    (900, true),
  ] as [(Double, Bool)])
  func `the motion has ended from the frame whose target reaches its duration`(
    target: Double,
    hasEnded: Bool,
  ) {
    let clock = MotionClock(lasting: 0.5, from: 100)

    #expect(clock.hasEnded(at: 100 + target) == hasEnded)
  }

  @Test(arguments: [-1.0 / 60, 0, 1.0 / 60, 900])
  func `a motion of no length has ended at any frame and shows its end`(target: Double) {
    let clock = MotionClock(lasting: 0, from: 100)

    #expect(clock.hasEnded(at: 100 + target))
    #expect(clock.seconds(at: 100 + target) == 0)
  }

  @Test
  func `the start and length it was made with are kept`() {
    let clock = MotionClock(lasting: 0.45, from: 12.5)

    #expect(clock.start == 12.5)
    #expect(clock.duration == 0.45)
  }
}
