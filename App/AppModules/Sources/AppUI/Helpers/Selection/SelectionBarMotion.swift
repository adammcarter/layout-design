import SwiftUI

/// How the selection bar comes and goes: a short fade with a slight scale, or at once when the
/// person has asked the Mac for less motion.
enum SelectionBarMotion {
  /// How long the bar takes to come or go, in seconds.
  static let duration: Double = 0.2

  /// The bar's way in and out: a fade, growing from a little smaller.
  static var transition: AnyTransition {
    .opacity.combined(with: .scale(scale: 0.92))
  }

  /// The animation the bar comes and goes with; none with Reduce Motion on.
  static func animation(reduceMotion: Bool) -> Animation? {
    reduceMotion ? nil : .smooth(duration: duration)
  }
}
