import Testing
@testable import MermaidRender

extension MermaidWebViewTests {
  /// Front matter whose YAML anchors and aliases could keep a page busy for minutes is refused
  /// before any page sees it; every other use of `&` and `*` draws.
  @MainActor
  struct MermaidRendererFrontMatterTests {
    @Test
    func `front matter with aliases nested eight deep is refused at once, with no page started`(
    ) async throws {
      var settings = MermaidRendererSettings.forTesting
      settings.deadline = .seconds(2)
      let renderer = MermaidRenderer.forTesting(settings: settings)
      let clock = ContinuousClock()
      let start = clock.now

      let outcome = await Task {
        try await renderer.render(MermaidSamples.aliasBomb(levels: 8), appearance: .light)
      }.result
      let took = start.duration(to: clock.now)

      #expect(throws: MermaidRenderError.cannotDraw(message: MermaidYAMLReferences.refusal)) {
        try outcome.get()
      }
      #expect(took < .milliseconds(250))
      #expect(renderer.webViewsStarted == 0)
      #expect(renderer.drawingsStartedForTesting == 0)
    }

    /// Kanban, flowchart and sequence texts read YAML in their shape data too (`@{ ... }`),
    /// with no front matter at all.
    @Test
    func `shape data with aliases nested seven deep is refused at once, with no page started`(
    ) async throws {
      var settings = MermaidRendererSettings.forTesting
      settings.deadline = .seconds(2)
      let renderer = MermaidRenderer.forTesting(settings: settings)
      let source = MermaidSamples.kanbanAliasBomb(cards: 7, levels: 7)
      let clock = ContinuousClock()
      let start = clock.now

      let outcome = await Task {
        try await renderer.render(source, appearance: .light)
      }.result
      let took = start.duration(to: clock.now)

      #expect(source.utf16.count == 4023)
      #expect(throws: MermaidRenderError.cannotDraw(message: MermaidYAMLReferences.refusal)) {
        try outcome.get()
      }
      #expect(took < .milliseconds(250))
      #expect(renderer.webViewsStarted == 0)
      #expect(renderer.drawingsStartedForTesting == 0)
    }

    /// Quotes are not looked at: a quoted value that starts with `&` or `*` is refused too,
    /// and the sentence says so.
    @Test(arguments: [
      "---\ntitle: \"&a\"\n---\nflowchart LR\n  A --> B",
      "---\ntitle: '*a'\n---\nflowchart LR\n  A --> B",
      "flowchart LR\n  A@{ shape: rect, label: \"&a\" }\n  A --> B",
    ])
    func `a quoted value that starts with an ampersand or a star is refused, and says so`(
      source: String,
    ) async {
      let renderer = MermaidRenderer.forTesting()

      let failure = await #expect(throws: MermaidRenderError.self) {
        try await renderer.render(source, appearance: .light)
      }

      let sentence = failure?.errorDescription ?? ""
      #expect(sentence.contains("YAML anchors or aliases"))
      #expect(sentence.contains("even in quotes"))
      #expect(sentence.contains("write the values out"))
      #expect(renderer.webViewsStarted == 0)
    }

    /// Mermaid takes the line after the opening `---` as the block's own, even when it is
    /// `---` too, so the front matter check must not close the block there.
    @Test
    func `a second line of three dashes is read by Mermaid as front matter, not its end`(
    ) async throws {
      let renderer = MermaidRenderer.forTesting()

      let picture = try await renderer.render(
        "---\n---\ntitle: T\n---\nflowchart LR\n  A --> B",
        appearance: .light,
      )

      #expect(picture.width > 0)
    }

    @Test(arguments: [
      "flowchart LR\n  A & B --> C",
      MermaidSamples.classes,
      MermaidSamples.entityRelationship,
      "erDiagram\n  A }o--o{ B : has",
      "flowchart LR\n  A[\"a * b\"] --> B",
      "---\ntitle: R&D plan\nconfig:\n  theme: dark\n---\nflowchart LR\n  A & B --> C",
      "---\ntitle: Classes\n---\n" + MermaidSamples.classes,
      "flowchart LR\n  A@{ shape: rect, label: \"a & b\" }\n  A & B --> C",
      "flowchart LR\n  A@{ shape: rounded }\n  B[\"a * b\"] --> A\n  C --> A",
      "flowchart LR\n  A[\"`**bold** and *slanted*`\"] --> B",
      "flowchart LR\n  A@{ shape: rect }\n  A --> B[\"`**bold**`\"]",
      "kanban\n  todo[Todo]\n    t1[Task]@{ ticket: T1, assigned: Ann }",
      "sequenceDiagram\n  participant A@{ \"type\": \"actor\" }\n  A->>A: hi",
    ])
    func `an ampersand or a star anywhere else still draws`(source: String) async throws {
      let renderer = MermaidRenderer.forTesting()

      let picture = try await renderer.render(source, appearance: .light)

      #expect(picture.width > 0)
    }
  }
}
