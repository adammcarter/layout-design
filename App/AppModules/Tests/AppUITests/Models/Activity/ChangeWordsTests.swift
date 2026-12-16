import CoreDiagram
import CoreGeometry
import Testing
@testable import AppUI

/// What a change from outside says in Recent Changes: one plain line for each thing a person
/// would notice, titles as the person sees them.
struct ChangeWordsTests {
  private typealias Shop = ChangeDiagrams

  /// The shop with what the edit does.
  private static func shop(_ edit: (inout Shop.Parts) throws -> Void) throws -> Diagram {
    try Shop.shop(edit)
  }

  /// The shop with Web Shop changed as the edit says.
  private static func changingWeb(_ edit: (inout DiagramShape) -> Void) throws -> Diagram {
    try shop { parts in
      edit(&parts.shapes[0])
    }
  }

  @Test
  func `an added box says its title and shows it`() throws {
    let before = try Shop.shop()
    let after = try Self.shop { parts in
      try parts.shapes.append(Shop.box("refunds", title: "Refunds"))
    }

    let lines = ChangeWords.lines(
      of: DiagramDifference(from: before, to: after),
      from: before,
      to: after,
    )

    #expect(try lines == [ChangeLine(
      kind: .added,
      words: "Added Refunds",
      item: Shop.identifier("refunds"),
    )])
  }

  @Test
  func `a removed box says its title, shows nothing, and takes its arrows and notes with it`(
  ) throws {
    let before = try Self.shop { parts in
      try parts.notes.append(Shop.note("note-1", on: "bank"))
    }
    let after = try Self.shop { parts in
      parts.shapes.removeLast()
      parts.connectors = []
    }

    let lines = ChangeWords.lines(
      of: DiagramDifference(from: before, to: after),
      from: before,
      to: after,
    )

    #expect(lines == [ChangeLine(kind: .removed, words: "Removed Bank", item: nil)])
  }

  @Test
  func `a new title alone is a rename that shows the box`() throws {
    let before = try Shop.shop()
    let after = try Self.changingWeb { shape in
      shape.title = "Storefront"
    }

    let lines = ChangeWords.lines(
      of: DiagramDifference(from: before, to: after),
      from: before,
      to: after,
    )

    #expect(try lines == [
      ChangeLine(
        kind: .changed,
        words: "Renamed Web Shop to Storefront",
        item: Shop.identifier("web"),
      ),
    ])
  }

  @Test(arguments: [
    ("a new subtitle", "Web Shop"),
    ("a new title and subtitle", "Storefront"),
    ("a new fill", "Web Shop"),
    ("a move by a person", "Web Shop"),
  ])
  func `any other noticeable change says Changed with the title after`(
    change: String,
    title: String,
  ) throws {
    let before = try Shop.shop()
    let after = try Self.changingWeb { shape in
      switch change {
      case "a new subtitle":
        shape.subtitle = "Swift"
      case "a new title and subtitle":
        shape.title = "Storefront"
        shape.subtitle = "Swift"
      case "a new fill":
        shape.fill = DiagramColor(red: 1, green: 0, blue: 0, opacity: 1)
      default:
        shape.position = DiagramPosition(point: Point(x: 0, y: 90), isPlacedByPerson: true)
      }
    }

    #expect(Shop.words(from: before, to: after) == ["Changed \(title)"])
  }

  @Test(arguments: [
    DiagramPosition?.none,
    DiagramPosition(point: Point(x: 50, y: 50), isPlacedByPerson: false),
  ])
  func `a position changed by layout alone says nothing`(position: DiagramPosition?) throws {
    let before = try Shop.shop()
    let after = try Self.changingWeb { shape in
      shape.position = position
    }

    #expect(Shop.words(from: before, to: after).isEmpty)
  }

  @Test
  func `an untitled box is a box`() throws {
    let before = try Shop.shop()
    let after = try Self.shop { parts in
      try parts.shapes.append(Shop.box("blank", title: ""))
      try parts.connectors.append(Shop.arrow("blank", "bank"))
    }

    #expect(Shop.words(from: before, to: after) == ["Added a box", "Connected a box to Bank"])
  }

  @Test
  func `an arrow added with its box gets its own line, which shows the arrow`() throws {
    let before = try Shop.shop()
    let after = try Self.shop { parts in
      try parts.shapes.append(Shop.box("refunds", title: "Refunds"))
      try parts.connectors.append(Shop.arrow("web", "refunds"))
    }

    let lines = ChangeWords.lines(
      of: DiagramDifference(from: before, to: after),
      from: before,
      to: after,
    )

    #expect(try lines == [
      ChangeLine(kind: .added, words: "Added Refunds", item: Shop.identifier("refunds")),
      ChangeLine(
        kind: .connected,
        words: "Connected Web Shop to Refunds",
        item: Shop.identifier("web--refunds"),
      ),
    ])
  }

  @Test
  func `a removed or changed arrow names its ends`() throws {
    let before = try Shop.shop()
    let removed = try Self.shop { parts in
      parts.connectors = []
    }
    let changed = try Self.shop { parts in
      parts.connectors[0].label = "pays"
    }

    let removing = ChangeWords.lines(
      of: DiagramDifference(from: before, to: removed),
      from: before,
      to: removed,
    )
    let changing = ChangeWords.lines(
      of: DiagramDifference(from: before, to: changed),
      from: before,
      to: changed,
    )

    #expect(removing == [
      ChangeLine(kind: .removed, words: "Removed the arrow from Web Shop to Bank", item: nil),
    ])
    #expect(try changing == [
      ChangeLine(
        kind: .changed,
        words: "Changed the arrow from Web Shop to Bank",
        item: Shop.identifier("web--bank"),
      ),
    ])
  }

  @Test
  func `notes are added, changed and removed as a note`() throws {
    let before = try Self.shop { parts in
      try parts.notes = [Shop.note("note-1"), Shop.note("note-2")]
    }
    let after = try Self.shop { parts in
      try parts.notes = [Shop.note("note-1", text: "Done"), Shop.note("note-3")]
    }

    let lines = ChangeWords.lines(
      of: DiagramDifference(from: before, to: after),
      from: before,
      to: after,
    )

    #expect(try lines == [
      ChangeLine(kind: .added, words: "Added a note", item: Shop.identifier("note-3")),
      ChangeLine(kind: .removed, words: "Removed a note", item: nil),
      ChangeLine(kind: .changed, words: "Changed a note", item: Shop.identifier("note-1")),
    ])
  }

  @Test
  func `a Mermaid card says its title, or a Mermaid card when it has none`() throws {
    let before = try Self.shop { parts in
      try parts.figures = [Shop.card("calls", title: "Calls"), Shop.card("old", title: "")]
    }
    let after = try Self.shop { parts in
      try parts.figures = [
        Shop.card("calls", title: "Checkout calls"),
        Shop.card("new", title: ""),
      ]
    }

    #expect(Shop.words(from: before, to: after) == [
      "Added a Mermaid card",
      "Removed a Mermaid card",
      "Renamed Calls to Checkout calls",
    ])
  }

  @Test
  func `a Mermaid card's lines carry the kind of change`() throws {
    let before = try Self.shop { parts in
      try parts.figures = [Shop.card("calls", title: "Calls"), Shop.card("old", title: "")]
    }
    let after = try Self.shop { parts in
      try parts.figures = [
        Shop.card("calls", title: "Checkout calls"),
        Shop.card("new", title: ""),
      ]
    }

    let kinds = ChangeWords.lines(
      of: DiagramDifference(from: before, to: after),
      from: before,
      to: after,
    ).map(\.kind)

    #expect(kinds == [.added, .removed, .changed])
  }

  @Test
  func `the diagram's own title and direction get lines that show nothing`() throws {
    let before = try Shop.shop()
    let after = try Self.shop { parts in
      parts.title = "Store"
      parts.direction = .right
    }

    let lines = ChangeWords.lines(
      of: DiagramDifference(from: before, to: after),
      from: before,
      to: after,
    )

    #expect(lines == [
      ChangeLine(kind: .changed, words: "Renamed the diagram to Store", item: nil),
      ChangeLine(kind: .changed, words: "Changed the diagram's direction", item: nil),
    ])
  }

  @Test
  func `a new order alone says nothing`() throws {
    let before = try Shop.shop()
    let after = try Self.shop { parts in
      parts.shapes.reverse()
    }

    #expect(Shop.words(from: before, to: after).isEmpty)
  }

  @Test(arguments: [
    ("Refunds", "Refunds"),
    (String(repeating: "a", count: 40), String(repeating: "a", count: 40)),
    (String(repeating: "a", count: 41), String(repeating: "a", count: 39) + "\u{2026}"),
    ("Two\nlines", "Two lines"),
  ])
  func `a long title is cut to forty characters with an ellipsis`(
    title: String,
    shown: String,
  ) throws {
    let before = try Shop.shop()
    let after = try Self.shop { parts in
      try parts.shapes.append(Shop.box("long", title: title))
    }

    #expect(Shop.words(from: before, to: after) == ["Added \(shown)"])
  }
}
