import Testing
@testable import MermaidRender

/// Flowchart, sequence and kanban texts read YAML in shape data, from each `@{` to the `}` that
/// ends it; the scan takes each block as far as any of them does, and finds an anchor or alias
/// in it as YAML would, or more often.
struct MermaidShapeDataTests {
  @Test(arguments: [
    MermaidSamples.kanbanAliasBomb(cards: 1, levels: 2),
    "flowchart LR\n  A@{ x: &a [1, 2], label: *a }\n  A --> B",
    "flowchart LR\n  A@{ label: *a }",
    "sequenceDiagram\n  participant A@{ \"type\": *a }\n  A->>A: hi",
    "sequenceDiagram\n  participant A@{\"x\":&a [1], \"type\":*a}",
    "flowchart LR\n  A@{ label: \"}\", x: *a }",
    "flowchart LR\n  A@{\n    x: &a 1,\n    label: *a\n  }",
    "flowchart LR\n  A@{ x: *a",
    "flowchart LR\n  A[\"@{ x: *a }\"]",
    "flowchart LR\n  A@{ label: \"\" }\n  B@{ x: *a }",
    "flowchart LR\n  A@{ label: \"x }\n  B --> *C",
    "flowchart LR\n  A@{ label: \"&a\" }",
    "flowchart LR\n  A@{ x: &\u{A0}a [1], label: *\u{A0}a }",
    "flowchart LR\n  A@{ x: &\u{85}a [1], label: *\u{85}a }",
    "flowchart LR\n  A@{ x: &\u{301}a [1], label: *\u{301}a }",
    "flowchart LR\n  A@{ x: !<tag:yaml.org,2002:seq>&a [1] }",
  ])
  func `an anchor or alias in shape data is found`(source: String) {
    #expect(MermaidShapeData(in: source).usesAnchorsOrAliases)
  }

  @Test(arguments: [
    "flowchart LR\n  A & B --> C\n  C --> *D",
    "flowchart LR\n  A@{ shape: rect, label: \"a & b\" }\n  A & B --> C",
    "flowchart LR\n  A@{ shape: rect }\n  C --> *D",
    "flowchart LR\n  A@{ shape: rect }\n  B[\"`**bold**`\"] --> A",
    "flowchart LR\n  A@{ label: \"a * b\" }",
    "flowchart LR\n  A@{ label: \"R&D\" }",
    "kanban\n  todo[Todo]\n    t1[Task]@{ ticket: T1, assigned: Ann }",
    "flowchart LR\n  A[\"a @ b { *c }\"]",
    "",
  ])
  func `text with no anchor or alias in shape data is not refused`(source: String) {
    #expect(!MermaidShapeData(in: source).usesAnchorsOrAliases)
  }

  /// A text of thousands of blocks is scanned in one pass, not one pass per block.
  @Test
  func `a text of many blocks is scanned quickly`() {
    let source = String(repeating: "@{\"", count: 6000) + "*a"
    let clock = ContinuousClock()
    let start = clock.now

    let found = MermaidShapeData(in: source).usesAnchorsOrAliases

    #expect(found)
    #expect(start.duration(to: clock.now) < .seconds(1))
  }
}
