import Testing
@testable import MermaidRender

extension MermaidWebViewTests {
  /// Only the answer to the drawing in flight is taken. Anything else that reaches the
  /// answer handler is dropped and never kept for a later drawing.
  @MainActor
  struct MermaidRendererAnswerTests {
    static func forgedAnswer(for request: Int) -> String {
      """
      window.webkit.messageHandlers.mermaidRender.postMessage({
        request: \(request),
        answer: { ok: true, width: 10, height: 10 },
      });
      return 'forged';
      """
    }

    @Test
    func `an answer for a request not in flight is dropped, never used later`() async throws {
      let renderer = MermaidRenderer.forTesting()
      _ = try await renderer.render(MermaidSamples.flowchart, appearance: .light)

      for request in [1, 2, 3, 99] {
        _ = try await renderer.runScriptForTesting(Self.forgedAnswer(for: request))
      }
      let picture = try await renderer.render(MermaidSamples.state, appearance: .light)

      #expect(picture.width != 10)
      #expect(picture.height != 10)
    }

    @Test
    func `an answer for another request does not end the drawing in flight`() async throws {
      let renderer = MermaidRenderer.forTesting()
      _ = try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      _ = try await renderer.runScriptForTesting(
        "window.mermaidRenderDiagram = () => new Promise(() => {}); return 'stalled'",
      )
      let (drawings, starting) = AsyncStream.makeStream(of: Int.self)
      renderer.onDrawingStartedForTesting = { request in
        starting.yield(request)
      }

      let stalled = Task {
        try await renderer.render(MermaidSamples.state, appearance: .light)
      }
      var started = drawings.makeAsyncIterator()
      let request = try #require(await started.next())
      _ = try await renderer.runScriptForTesting(Self.forgedAnswer(for: request + 1))
      _ = try await renderer.runScriptForTesting("return 'settled'")
      _ = try await renderer.runScriptForTesting("return 'settled'")
      let inFlight = renderer.pageForTesting?.requestInFlightForTesting
      stalled.cancel()
      let outcome = await stalled.result
      renderer.onDrawingStartedForTesting = nil

      #expect(inFlight == request)
      #expect(throws: MermaidRenderError.cancelled) {
        try outcome.get()
      }
    }
  }
}
