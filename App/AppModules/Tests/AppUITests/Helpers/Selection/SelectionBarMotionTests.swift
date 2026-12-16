import SwiftUI
import Testing
@testable import AppUI

/// The selection bar comes and goes with a short animation, and at once when the Mac's Reduce
/// Motion is on.
struct SelectionBarMotionTests {
  @Test
  func `with Reduce Motion on the bar comes and goes at once`() {
    #expect(SelectionBarMotion.animation(reduceMotion: true) == nil)
  }

  @Test
  func `otherwise it animates, briefly`() {
    #expect(SelectionBarMotion.animation(reduceMotion: false) != nil)
    #expect(SelectionBarMotion.duration > 0)
    #expect(SelectionBarMotion.duration <= 0.3)
  }
}
