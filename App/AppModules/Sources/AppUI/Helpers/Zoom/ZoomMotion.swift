import SwiftUI

/// The motion a zoom made with a control gives the percentage in the zoom pill. The canvas
/// glides by itself; this makes the number roll to the zoom the canvas is going to.
enum ZoomMotion {
  /// Makes a zoom a control asked for, with the percentage rolling to its new number.
  @MainActor
  static func rolling(_ zoom: () -> Void) {
    withAnimation(.snappy(duration: 0.3), zoom)
  }
}
