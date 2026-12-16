import Foundation
import Testing
@testable import MermaidRender

extension MermaidWebViewTests {
  @MainActor
  struct MermaidRendererLibraryTests {
    @Test
    func `a missing library gives libraryMissing, never a crash`() async throws {
      let empty = try TemporaryFolder.make()
      defer {
        try? FileManager.default.removeItem(at: empty)
      }
      let renderer = MermaidRenderer.forTesting(
        locator: MermaidLibraryLocator(searchPlaces: [empty]),
      )

      await #expect(throws: MermaidRenderError.libraryMissing) {
        try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      }
      #expect(renderer.webViewsStarted == 0)
    }
  }
}
