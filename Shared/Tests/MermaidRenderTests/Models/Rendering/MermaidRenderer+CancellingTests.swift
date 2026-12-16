import Testing
@testable import MermaidRender

extension MermaidWebViewTests {
  /// A caller that stops waiting stops its render: waiting its turn, it leaves without drawing;
  /// drawing, its page is torn down and the next render starts at once on a fresh one. The
  /// clock is the real one with a long deadline, so a render that ignored cancellation would
  /// show as one that took the whole deadline.
  @MainActor
  struct MermaidRendererCancellingTests {
    static let deadline: Duration = .seconds(30)

    static let stall = "window.mermaidRenderDiagram = () => new Promise(() => {}); return 'stalled'"

    @Test
    func `a render cancelled while waiting its turn leaves without drawing`() async throws {
      let (renderer, drawings) = try await Self.stalledRenderer()
      let drawingsBefore = renderer.drawingsStartedForTesting
      let clock = ContinuousClock()
      let start = clock.now
      let stalled = Task {
        try await renderer.render(MermaidSamples.state, appearance: .light)
      }
      var started = drawings.makeAsyncIterator()
      let first = await started.next()

      let waiting = Task {
        try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      }
      await Task.yield()
      try #require(renderer.queuedRendersForTesting == 1)
      waiting.cancel()
      let waitingOutcome = await waiting.result
      stalled.cancel()
      _ = await stalled.result
      renderer.onDrawingStartedForTesting = nil

      #expect(throws: MermaidRenderError.cancelled) {
        try waitingOutcome.get()
      }
      #expect(first != nil)
      #expect(start.duration(to: clock.now) < Self.deadline)
      #expect(renderer.drawingsStartedForTesting == drawingsBefore + 1)
    }

    @Test
    func `a render cancelled while drawing ends at once, and the next is drawn on a fresh page`()
      async throws
    {
      let (renderer, drawings) = try await Self.stalledRenderer()
      let clock = ContinuousClock()
      let start = clock.now
      let stalled = Task {
        try await renderer.render(MermaidSamples.state, appearance: .light)
      }
      var started = drawings.makeAsyncIterator()
      _ = await started.next()

      let next = Task {
        try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      }
      stalled.cancel()
      let stalledOutcome = await stalled.result
      let picture = try await next.value
      renderer.onDrawingStartedForTesting = nil

      #expect(throws: MermaidRenderError.cancelled) {
        try stalledOutcome.get()
      }
      #expect(picture.width > 0)
      #expect(start.duration(to: clock.now) < Self.deadline)
      #expect(renderer.webViewsStarted == 2)
    }

    /// A renderer whose page never answers, and the drawings it starts.
    private static func stalledRenderer() async throws -> (MermaidRenderer, AsyncStream<Int>) {
      var settings = MermaidRendererSettings.forTesting
      settings.deadline = deadline
      let renderer = MermaidRenderer.forTesting(settings: settings)
      _ = try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      _ = try await renderer.runScriptForTesting(stall)

      let (drawings, starting) = AsyncStream.makeStream(of: Int.self)
      renderer.onDrawingStartedForTesting = { request in
        starting.yield(request)
      }
      return (renderer, drawings)
    }
  }
}
