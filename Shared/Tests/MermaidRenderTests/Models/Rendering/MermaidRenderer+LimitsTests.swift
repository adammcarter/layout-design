import Testing
@testable import MermaidRender

extension MermaidWebViewTests {
  /// A picture too big to show is refused before the web view is made its size, and a PDF too
  /// big to keep is refused once made. The page is made to report a size by hand, since no
  /// text found makes Mermaid draw one this big.
  @MainActor
  struct MermaidRendererLimitsTests {
    static func reporting(
      width: String,
      height: String,
    ) -> String {
      """
      window.mermaidRenderDiagram = async () => ({
        ok: true,
        width: \(width),
        height: \(height),
      });
      return 'reporting';
      """
    }

    @Test(arguments: [
      ("16001", "10"),
      ("10", "16001"),
      ("1e9", "10"),
      ("Infinity", "10"),
      ("10", "-Infinity"),
      ("NaN", "10"),
    ])
    func `a size over the cap or not a number is refused before the web view grows`(
      width: String,
      height: String,
    ) async throws {
      let renderer = MermaidRenderer.forTesting()
      _ = try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      _ = try await renderer.runScriptForTesting(Self.reporting(width: width, height: height))

      await #expect(throws: MermaidRenderError.tooLarge) {
        try await renderer.render(MermaidSamples.state, appearance: .light)
      }
      let frame = try #require(renderer.pageForTesting?.webViewForTesting?.frame)
      #expect(frame.width <= MermaidRenderer.maximumPictureSide)
      #expect(frame.height <= MermaidRenderer.maximumPictureSide)
    }

    @Test
    func `a size right at the cap is drawn`() async throws {
      let renderer = MermaidRenderer.forTesting()
      _ = try await renderer.render(MermaidSamples.flowchart, appearance: .light)
      _ = try await renderer.runScriptForTesting(Self.reporting(width: "16000", height: "10"))

      let picture = try await renderer.render(MermaidSamples.state, appearance: .light)

      #expect(MermaidRenderer.maximumPictureSide == 16000)
      #expect(picture.width == 16000)
    }

    @Test
    func `a PDF over the byte cap is refused`() async throws {
      var settings = MermaidRendererSettings.forTesting
      settings.maximumPDFBytes = 1000
      let renderer = MermaidRenderer.forTesting(settings: settings)

      await #expect(throws: MermaidRenderError.tooLarge) {
        try await renderer.render(MermaidSamples.sequence, appearance: .light)
      }
      #expect(MermaidRenderer.maximumPDFBytes == 8 * 1024 * 1024)
    }
  }
}
