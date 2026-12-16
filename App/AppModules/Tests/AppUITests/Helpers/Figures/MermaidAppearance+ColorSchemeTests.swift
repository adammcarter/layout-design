import MermaidRender
import SwiftUI
import Testing
@testable import AppUI

/// A window's pictures are drawn for the canvas they sit on: light or dark as the window is.
struct MermaidAppearanceColorSchemeTests {
  @Test(arguments: [(ColorScheme.light, MermaidAppearance.light), (.dark, .dark)])
  func `a window's colour scheme picks the pictures' appearance`(
    scheme: ColorScheme,
    appearance: MermaidAppearance,
  ) {
    #expect(MermaidAppearance(scheme) == appearance)
  }
}
