import Testing
@testable import MermaidRender

extension MermaidWebViewTests {
  /// After several renders in a row run out of time, every render is refused at once for a
  /// while, with no page started, so a diagram of slow texts cannot leave a busy page process
  /// behind for each of them.
  @MainActor
  struct MermaidRendererBreakerTests {
    private static let deadline = Duration.seconds(15)
    private static let coolOff = Duration.seconds(60)

    private static func settings(timeOutsBeforePause: Int = 3) -> MermaidRendererSettings {
      var settings = MermaidRendererSettings.forTesting
      settings.deadline = deadline
      settings.timeOutsBeforePause = timeOutsBeforePause
      settings.timeOutWindow = coolOff
      settings.pauseAfterTimeOuts = coolOff
      settings.refusesYAMLReferences = false
      return settings
    }

    /// Renders a text that keeps the page busy for a while, and moves the clock past the
    /// deadline as soon as the page starts on it.
    private static func timeOut(
      _ renderer: MermaidRenderer,
      clock: ManualClock,
    ) async -> Result<MermaidPicture, any Error> {
      renderer.onDrawingStartedForTesting = { _ in
        clock.advance(by: deadline)
      }
      let outcome = await Task {
        try await renderer.render(MermaidSamples.aliasBomb(levels: 6), appearance: .light)
      }.result
      renderer.onDrawingStartedForTesting = nil
      return outcome
    }

    private static func draw(_ renderer: MermaidRenderer) async
      -> Result<MermaidPicture, any Error>
    {
      await Task {
        try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      }.result
    }

    @Test
    func `three time-outs within the window pause drawing: the next is refused at once, no page`(
    ) async throws {
      let clock = ManualClock()
      let renderer = MermaidRenderer.forTesting(settings: Self.settings(), clock: clock)
      for _ in 1 ... 3 {
        let outcome = await Self.timeOut(renderer, clock: clock)
        #expect(throws: MermaidRenderError.timedOut) {
          try outcome.get()
        }
      }
      let pagesStarted = renderer.webViewsStarted

      let next = await Self.draw(renderer)

      #expect(throws: MermaidRenderError.paused) {
        try next.get()
      }
      #expect(renderer.webViewsStarted == pagesStarted)
      #expect(renderer.drawingsStartedForTesting == 3)
    }

    @Test
    func `a render waiting its turn when drawing pauses is refused without a page`() async throws {
      let clock = ManualClock()
      let renderer = MermaidRenderer.forTesting(
        settings: Self.settings(timeOutsBeforePause: 1),
        clock: clock,
      )
      let (waiting, counting) = AsyncStream.makeStream(of: Int.self)
      renderer.onDrawingStartedForTesting = { _ in
        counting.yield(renderer.queuedRendersForTesting)
        clock.advance(by: Self.deadline)
      }

      let slow = Task {
        try await renderer.render(MermaidSamples.aliasBomb(levels: 6), appearance: .light)
      }
      let queued = Task {
        try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      }
      let slowOutcome = await slow.result
      let queuedOutcome = await queued.result
      counting.finish()
      var counts = waiting.makeAsyncIterator()

      #expect(await counts.next() == 1)
      #expect(throws: MermaidRenderError.timedOut) {
        try slowOutcome.get()
      }
      #expect(throws: MermaidRenderError.paused) {
        try queuedOutcome.get()
      }
      #expect(renderer.webViewsStarted == 1)
    }

    /// Only busy pages are counted, within the window, so a picture between time-outs leaves
    /// the count as it is.
    @Test
    func `a picture between time-outs does not start the count again`() async throws {
      let clock = ManualClock()
      let renderer = MermaidRenderer.forTesting(
        settings: Self.settings(timeOutsBeforePause: 2),
        clock: clock,
      )

      _ = await Self.timeOut(renderer, clock: clock)
      let between = await Self.draw(renderer)
      _ = await Self.timeOut(renderer, clock: clock)
      let next = await Self.draw(renderer)

      #expect(try between.get().width > 0)
      #expect(throws: MermaidRenderError.paused) {
        try next.get()
      }
    }

    @Test
    func `a time-out as old as the window is no longer counted`() async throws {
      let clock = ManualClock()
      let renderer = MermaidRenderer.forTesting(
        settings: Self.settings(timeOutsBeforePause: 2),
        clock: clock,
      )

      _ = await Self.timeOut(renderer, clock: clock)
      clock.advance(by: Self.coolOff)
      _ = await Self.timeOut(renderer, clock: clock)
      let next = await Self.draw(renderer)

      #expect(try next.get().width > 0)
    }

    /// A page whose content process ended after it was given the text may have been busy
    /// with it, so it counts like a time-out.
    @Test
    func `a page that ends after it was given the text counts like a time-out`() async throws {
      let renderer = MermaidRenderer.forTesting(
        settings: Self.settings(timeOutsBeforePause: 1),
        clock: ManualClock(),
      )
      renderer.onDrawingStartedForTesting = { _ in
        guard
          let webView = renderer.pageForTesting?.webViewForTesting,
          let navigationGuard = webView.navigationDelegate as? MermaidNavigationGuard
        else {
          Issue.record("no page to end")
          return
        }
        navigationGuard.webViewWebContentProcessDidTerminate(webView)
      }

      let ended = await Self.draw(renderer)
      renderer.onDrawingStartedForTesting = nil
      let next = await Self.draw(renderer)

      let failure = #expect(throws: MermaidRenderError.self) {
        try ended.get()
      }
      guard case .webViewFailed = failure else {
        Issue.record("expected webViewFailed, got \(String(describing: failure))")
        return
      }
      #expect(throws: MermaidRenderError.paused) {
        try next.get()
      }
    }

    /// A text that never reached a page cannot have kept one busy.
    @Test
    func `a deadline before the page started is not counted`() async throws {
      let clock = ManualClock()
      let renderer = MermaidRenderer.forTesting(
        settings: Self.settings(timeOutsBeforePause: 1),
        clock: clock,
      )

      let first = Task {
        try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      }
      await clock.waitForSleeper()
      clock.advance(by: Self.deadline)
      _ = await first.result
      let next = await Self.draw(renderer)

      #expect(try next.get().width > 0)
    }

    @Test
    func `after the cool-off a render is tried again and draws`() async throws {
      let clock = ManualClock()
      let renderer = MermaidRenderer.forTesting(
        settings: Self.settings(timeOutsBeforePause: 2),
        clock: clock,
      )
      _ = await Self.timeOut(renderer, clock: clock)
      _ = await Self.timeOut(renderer, clock: clock)
      let paused = await Self.draw(renderer)

      clock.advance(by: Self.coolOff)
      let next = await Self.draw(renderer)

      #expect(throws: MermaidRenderError.paused) {
        try paused.get()
      }
      #expect(try next.get().width > 0)
    }

    /// The pause is as long as the window, so the time-outs that paused drawing have aged out
    /// when it ends, and one more time-out does not pause it again.
    @Test
    func `after the cool-off one more time-out does not pause drawing again`() async throws {
      let clock = ManualClock()
      let renderer = MermaidRenderer.forTesting(
        settings: Self.settings(timeOutsBeforePause: 2),
        clock: clock,
      )
      _ = await Self.timeOut(renderer, clock: clock)
      _ = await Self.timeOut(renderer, clock: clock)
      clock.advance(by: Self.coolOff)

      let tried = await Self.timeOut(renderer, clock: clock)
      let next = await Self.draw(renderer)

      #expect(throws: MermaidRenderError.timedOut) {
        try tried.get()
      }
      #expect(try next.get().width > 0)
    }
  }
}
