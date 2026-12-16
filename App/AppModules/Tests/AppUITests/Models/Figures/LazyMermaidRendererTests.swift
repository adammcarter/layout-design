import MermaidRender
import SwiftUI
import Testing
@testable import AppUI

/// The app's one Mermaid renderer: made the first time a picture is asked for, and handed to every
/// window through the environment.
@MainActor
struct LazyMermaidRendererTests {
  @Test
  func `no renderer is made until a picture is first asked for`() async {
    let lazy = LazyMermaidRenderer()
    #expect(!lazy.isStarted)

    await #expect(throws: MermaidRenderError.blank) {
      try await lazy.render("   ", appearance: .light)
    }

    #expect(lazy.isStarted)
  }

  @Test
  func `every window is handed the same one renderer`() throws {
    let one = try #require(EnvironmentValues().mermaidRendering as? LazyMermaidRenderer)
    let other = try #require(EnvironmentValues().mermaidRendering as? LazyMermaidRenderer)

    #expect(one === other)
  }
}
