import Testing
@testable import MermaidRender

extension MermaidWebViewTests {
  /// Settings in the text, through an %%{init}%% directive or front matter, cannot loosen
  /// the security level or bring shadows (bitmaps) back.
  @MainActor
  struct MermaidRendererDirectiveTests {
    nonisolated static let shadow = MermaidSamples.css(
      "rect, path, line, polygon, text",
      "filter: drop-shadow(3px 3px 3px black) !important;",
    )

    nonisolated static let mark = "document.body.setAttribute('data-ran', 'yes')"

    nonisolated static func directive(_ settings: String) -> String {
      "%%{init: " + settings + "}%%\n"
    }

    nonisolated static func frontMatter(_ settings: String) -> String {
      "---\nconfig:\n  " + settings + "\n---\n"
    }

    @Test(arguments: [
      directive("{\"themeCSS\": \"" + shadow + "\"}"),
      frontMatter("themeCSS: \"" + shadow + "\""),
    ])
    func `the text cannot bring shadows back`(settings: String) async throws {
      let renderer = MermaidRenderer.forTesting()

      let picture = try await renderer.render(
        settings + MermaidSamples.sequence,
        appearance: .light,
      )

      #expect(try PDFInspection(picture.pdf).imageCount == 0)
    }

    /// Mermaid only checks that themeCSS's braces balance, then parses it as CSS and puts every
    /// rule under the drawing's id, so even CSS that tries to close that scope early stays in it.
    @Test(arguments: [
      directive("{\"themeCSS\": \"html { background-color: red; }\"}"),
      directive("{\"themeCSS\": \"a{content:\\\"{\\\"} } html { background-color: red; }\"}"),
      frontMatter("themeCSS: 'a{content:\"{\"} } html { background-color: red; }'"),
    ])
    func `CSS in the text stays inside the drawing`(settings: String) async throws {
      let renderer = MermaidRenderer.forTesting()

      _ = try? await renderer.render(settings + MermaidSamples.flowchart, appearance: .light)
      let background = try await renderer.runScriptForTesting(
        "return getComputedStyle(document.documentElement).backgroundColor",
      )

      #expect(background == "rgba(0, 0, 0, 0)")
    }

    @Test(arguments: [
      directive("{\"securityLevel\": \"loose\"}"),
      frontMatter("securityLevel: loose"),
    ])
    func `the text cannot loosen the security level, even with the page's policy off`(
      settings: String,
    ) async throws {
      var configuration = MermaidRendererSettings.forTesting
      configuration.locks = .blockedLoads
      let renderer = MermaidRenderer.forTesting(settings: configuration)

      _ = try? await renderer.render(
        settings + "flowchart LR\n  A[\"<img src=x onerror=\(Self.mark)> a\"] --> B",
        appearance: .light,
      )
      let ran = try await renderer.runScriptForTesting(
        "return String(document.body.getAttribute('data-ran'))",
      )

      #expect(ran == "null")
    }
  }
}
