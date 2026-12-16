import AppKit
import CanvasRender

/// Plays a change's motion by a display link of the canvas, in step with the display it is on.
/// Its first frame starts the clock (`MotionClock`) from when the frame before it was shown,
/// the one showing the motion's start, and every frame then shows the motion at the time it will
/// be shown. At the end it shows the end, stops and reports the end once; stopped any earlier,
/// it shows and reports nothing more.
@MainActor
final class MotionLink: NSObject {
  /// Whether the link still runs: until the motion ends or the link is stopped.
  private(set) var isRunning = true

  private let duration: Double
  private let moveTo: @MainActor (CGFloat) -> Void
  private let end: @MainActor () -> Void
  private var clock: MotionClock?
  private var link: CADisplayLink?

  /// Starts playing a motion of the duration by a display link of the view: `moveTo` is handed
  /// the motion's seconds at each frame and `end` is called once it has shown its end. The link
  /// calls back on the main run loop, in every mode, so a drag or a live resize never stalls it.
  init(
    view: NSView,
    lasting duration: Double,
    moveTo: @escaping @MainActor (CGFloat) -> Void,
    end: @escaping @MainActor () -> Void,
  ) {
    self.duration = duration
    self.moveTo = moveTo
    self.end = end
    super.init()

    let link = view.displayLink(target: self, selector: #selector(step))
    link.add(to: .main, forMode: .common)
    self.link = link
  }

  /// One frame: when the last frame was shown and when this one will be.
  func tick(
    shownAt shown: Double,
    target: Double,
  ) {
    guard isRunning else {
      return
    }

    let clock = clock ?? MotionClock(lasting: duration, from: shown)
    self.clock = clock
    moveTo(CGFloat(clock.seconds(at: target)))
    if clock.hasEnded(at: target) {
      stop()
      end()
    }
  }

  /// Stops the link for good, so it holds the view no longer; the motion shows nothing more.
  func stop() {
    isRunning = false
    link?.invalidate()
    link = nil
  }

  @objc
  private func step(_ link: CADisplayLink) {
    tick(shownAt: link.timestamp, target: link.targetTimestamp)
  }
}
