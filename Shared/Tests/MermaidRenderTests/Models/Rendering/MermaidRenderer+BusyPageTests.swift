import Testing
@testable import MermaidRender

extension MermaidWebViewTests {
  /// A text can keep the page busy inside Mermaid for longer than the deadline. At the
  /// deadline the page goes for good, whatever it is doing, and the next text is drawn on a
  /// fresh one.
  @MainActor
  struct MermaidRendererBusyPageTests {
    @Test
    func `a text that keeps the page busy times out, its web view goes, and the next works`()
      async throws
    {
      var settings = MermaidRendererSettings.forTesting
      settings.deadline = .seconds(15)
      settings.refusesYAMLReferences = false
      let clock = ManualClock()
      let renderer = MermaidRenderer.forTesting(settings: settings, clock: clock)
      _ = try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      weak let busyWebView = renderer.pageForTesting?.webViewForTesting
      let (started, starting) = AsyncStream.makeStream(of: Int.self)
      renderer.onDrawingStartedForTesting = { request in
        starting.yield(request)
      }

      let busy = Task {
        try await renderer.render(MermaidSamples.aliasBomb(levels: 7), appearance: .light)
      }
      var drawings = started.makeAsyncIterator()
      _ = await drawings.next()
      await clock.waitForSleeper()
      clock.advance(by: .seconds(15))
      let outcome = await busy.result
      renderer.onDrawingStartedForTesting = nil
      let next = try await renderer.render(MermaidSamples.flowchart, appearance: .light)

      #expect(throws: MermaidRenderError.timedOut) {
        try outcome.get()
      }
      #expect(busyWebView == nil)
      #expect(next.width > 0)
      #expect(renderer.webViewsStarted == 2)
    }

    /// A text that never reached a page says nothing about the text, so it is not called slow.
    @Test
    func `a deadline before the page has started is a web view failure, not a time-out`()
      async throws
    {
      let clock = ManualClock()
      let renderer = MermaidRenderer.forTesting(clock: clock)

      let first = Task {
        try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      }
      await clock.waitForSleeper()
      clock.advance(by: MermaidRendererSettings.forTesting.deadline)
      let outcome = await first.result
      let next = Task {
        try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      }
      let picture = try await next.value

      let failure = #expect(throws: MermaidRenderError.self) {
        try outcome.get()
      }
      guard case .webViewFailed = failure else {
        Issue.record("expected webViewFailed, got \(String(describing: failure))")
        return
      }
      #expect(picture.width > 0)
    }
  }
}
