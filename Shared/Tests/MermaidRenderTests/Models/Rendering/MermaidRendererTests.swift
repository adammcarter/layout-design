import Testing
@testable import MermaidRender

extension MermaidWebViewTests {
  @MainActor
  struct MermaidRendererTests {
    @Test(arguments: MermaidSamples.allKinds)
    func `each kind of diagram becomes one page of its own size, the same each time`(
      source: String,
    ) async throws {
      let renderer = MermaidRenderer.forTesting()

      let first = try await renderer.render(source, appearance: .light)
      let second = try await renderer.render(source, appearance: .light)

      let pdf = try PDFInspection(first.pdf)
      #expect(pdf.pageCount == 1)
      #expect(first.width > 0)
      #expect(first.height > 0)
      #expect(Double(pdf.mediaBox.width) == first.width)
      #expect(Double(pdf.mediaBox.height) == first.height)
      #expect(second.width == first.width)
      #expect(second.height == first.height)
    }

    /// Mermaid draws drop shadows on the sequence diagram's boxes, which a PDF would hold
    /// as bitmaps.
    @Test(arguments: MermaidSamples.allKinds)
    func `the picture holds no bitmaps, even where Mermaid draws shadows`(
      source: String,
    ) async throws {
      let renderer = MermaidRenderer.forTesting()

      let picture = try await renderer.render(source, appearance: .light)

      #expect(try PDFInspection(picture.pdf).imageCount == 0)
    }

    @Test(arguments: MermaidAppearance.allCases)
    func `the background is see-through`(appearance: MermaidAppearance) async throws {
      let renderer = MermaidRenderer.forTesting()

      let picture = try await renderer.render(MermaidSamples.state, appearance: appearance)

      #expect(try PDFInspection(picture.pdf).cornerAlpha == 0)
    }

    @Test
    func `text Mermaid cannot read gives Mermaid's own message, and the next render works`()
      async throws
    {
      let renderer = MermaidRenderer.forTesting()

      let refusal = await #expect(throws: MermaidRenderError.self) {
        try await renderer.render(MermaidSamples.unparsable, appearance: .light)
      }
      let next = try await renderer.render(MermaidSamples.flowchart, appearance: .light)

      guard case let .cannotDraw(message) = refusal else {
        Issue.record("expected cannotDraw, got \(String(describing: refusal))")
        return
      }
      #expect(message.contains("line 2"))
      #expect(next.width > 0)
      #expect(renderer.webViewsStarted == 1)
    }

    @Test(arguments: ["", " ", "\n\t  \n"])
    func `blank text is refused without starting a web view`(source: String) async {
      let renderer = MermaidRenderer.forTesting()

      await #expect(throws: MermaidRenderError.blank) {
        try await renderer.render(source, appearance: .light)
      }
      #expect(renderer.webViewsStarted == 0)
    }

    @Test
    func `text one past the limit is refused without starting a web view`() async {
      let renderer = MermaidRenderer.forTesting()
      let limit = MermaidRenderer.maximumSourceLength

      await #expect(throws: MermaidRenderError.tooLong(limit: limit)) {
        try await renderer.render(
          MermaidSamples.flowchart(length: limit + 1),
          appearance: .light,
        )
      }
      #expect(renderer.webViewsStarted == 0)
    }

    @Test
    func `text exactly at the limit is drawn`() async throws {
      let renderer = MermaidRenderer.forTesting()
      let source = MermaidSamples.flowchart(length: MermaidRenderer.maximumSourceLength)

      let picture = try await renderer.render(source, appearance: .light)

      #expect(source.utf16.count == MermaidRenderer.maximumSourceLength)
      #expect(picture.width > 0)
    }

    @Test
    func `an error Mermaid draws as a picture is a failure, never a picture`() async throws {
      var settings = MermaidRendererSettings.forTesting
      settings.mermaidTextLimit = 20
      let renderer = MermaidRenderer.forTesting(settings: settings)

      let refusal = await #expect(throws: MermaidRenderError.self) {
        try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      }
      let next = try await renderer.render("graph LR\n  A --> B", appearance: .light)

      guard case .cannotDraw = refusal else {
        Issue.record("expected cannotDraw, got \(String(describing: refusal))")
        return
      }
      #expect(next.width > 0)
    }

    @Test
    func `light and dark give different pictures of the same size`() async throws {
      let renderer = MermaidRenderer.forTesting()

      let light = try await renderer.render(MermaidSamples.sequence, appearance: .light)
      let dark = try await renderer.render(MermaidSamples.sequence, appearance: .dark)

      let lightInk = try PDFInspection(light.pdf).inkBrightness
      let darkInk = try PDFInspection(dark.pdf).inkBrightness
      #expect(lightInk > darkInk + 0.2)
      #expect(abs(light.width - dark.width) <= light.width * 0.1)
      #expect(abs(light.height - dark.height) <= light.height * 0.1)
    }

    @Test
    func `the web view is replaced after its share of renders, and drawing carries on`()
      async throws
    {
      var settings = MermaidRendererSettings.forTesting
      settings.rendersPerWebView = 2
      let renderer = MermaidRenderer.forTesting(settings: settings)

      var widths: [Double] = []
      for _ in 0 ..< 5 {
        try await widths.append(renderer.render(MermaidSamples.state, appearance: .light).width)
      }

      #expect(renderer.webViewsStarted == 3)
      #expect(Set(widths).count == 1)
    }

    @Test
    func `a render that never finishes times out at the deadline, and the next one works`()
      async throws
    {
      var settings = MermaidRendererSettings.forTesting
      settings.deadline = .seconds(15)
      let clock = ManualClock()
      let renderer = MermaidRenderer.forTesting(settings: settings, clock: clock)
      _ = try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      weak let stalledWebView = renderer.pageForTesting?.webViewForTesting
      _ = try await renderer.runScriptForTesting(
        "window.mermaidRenderDiagram = () => new Promise(() => {}); return 'stalled'",
      )

      let stalled = Task {
        try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      }
      await clock.waitForSleeper()
      clock.advance(by: .seconds(14))
      clock.advance(by: .seconds(1))
      let outcome = await stalled.result
      let next = try await renderer.render(MermaidSamples.flowchart, appearance: .light)

      #expect(throws: MermaidRenderError.timedOut) {
        try outcome.get()
      }
      #expect(next.width > 0)
      #expect(renderer.webViewsStarted == 2)
      #expect(stalledWebView == nil)
    }
  }
}
