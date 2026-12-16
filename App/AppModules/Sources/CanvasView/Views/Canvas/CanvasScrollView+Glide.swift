import AppKit

extension CanvasScrollView {
  /// Plays a glide in AppKit's animator's place: it is handed a way to move the glide to a part
  /// of the way along, from 0 to 1, and a way to end it, and moves the glide on itself.
  typealias GlidePlayer = (
    _ moveTo: @escaping @MainActor (CGFloat) -> Void,
    _ end: @escaping @MainActor () -> Void,
  ) -> Void

  /// Plays a glide from its start to its end: by the glide player when one is set, else by
  /// AppKit's animator. Its end is reported under its number, which tells the end of a glide
  /// that was replaced from the newest glide's.
  func play(glideNumber number: Int) {
    let end: @MainActor () -> Void = { [weak self] in
      self?.glideEnded(number)
    }
    guard let glidePlayer else {
      animateGlide(then: end)
      return
    }

    glidePlayer(
      { [weak self] progress in
        self?.glideProgress = progress
      },
      end,
    )
  }

  /// Moves the glide under way from start to end with AppKit's animator over the glide time,
  /// easing in and out, as real time passes, then calls `end` when AppKit reports its end.
  func animateGlide(then end: @escaping @MainActor () -> Void) {
    NSAnimationContext.runAnimationGroup { context in
      context.duration = Self.glideTime
      context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
      animator().glideProgress = 1
    } completionHandler: {
      MainActor.assumeIsolated {
        end()
      }
    }
  }
}
