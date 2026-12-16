import Testing
@testable import MermaidRender

extension MermaidWebViewTests {
  @MainActor
  struct MermaidPageTests {
    @Test
    func `closing the page ends a PDF still being made, and lets go of the web view`()
      async throws
    {
      let renderer = MermaidRenderer.forTesting()
      _ = try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      let page = try #require(renderer.pageForTesting)

      let making = Task {
        try await page.makePDF(width: 200, height: 100)
      }
      await Task.yield()
      page.close()
      let outcome = await making.result

      let failure = #expect(throws: MermaidRenderError.self) {
        try outcome.get()
      }
      guard case .webViewFailed = failure else {
        Issue.record("expected webViewFailed, got \(String(describing: failure))")
        return
      }
      #expect(page.webViewForTesting == nil)
    }
  }
}
