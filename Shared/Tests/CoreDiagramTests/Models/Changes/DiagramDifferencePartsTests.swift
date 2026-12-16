import CoreDiagram
import CoreGeometry
import Testing

/// Every field of a changed item is reported under one named part, so an item is never
/// changed with nothing said about what changed; several parts at once are all reported.
struct DiagramDifferencePartsTests {
  /// One change to one field of an item in `EditSample.diagram()`, and the part it reads as.
  struct Case<Item: Sendable>: Sendable, CustomTestStringConvertible {
    let testDescription: String
    let parts: ChangedParts
    let change: @Sendable (inout Item) throws -> Void
  }

  static let badge = DiagramBadge(text: "New", color: Sample.color)

  static let shapeCases: [Case<DiagramShape>] = [
    Case(testDescription: "title", parts: .text) { $0.title = "Renamed" },
    Case(testDescription: "subtitle", parts: .text) { $0.subtitle = "Go" },
    Case(testDescription: "detail", parts: .text) { $0.detail = "More" },
    Case(testDescription: "form", parts: .style) { $0.form = .diamond },
    Case(testDescription: "icon", parts: .style) { $0.icon = .cloud },
    Case(testDescription: "fill", parts: .style) { $0.fill = nil },
    Case(testDescription: "outline", parts: .style) { $0.outline.width = 3 },
    Case(testDescription: "corner radius", parts: .style) { $0.cornerRadius = 12 },
    Case(testDescription: "badge", parts: .style) { $0.badge = badge },
    Case(testDescription: "crossed out", parts: .style) { $0.isCrossedOut = true },
    Case(testDescription: "preset name", parts: .style) { shape in
      shape.presetName = try PresetName(validating: "service")
    },
    Case(testDescription: "container", parts: .structure) { shape in
      shape.container = try Sample.identifier("system")
    },
    Case(testDescription: "size", parts: .size) { shape in
      shape.size = Size(width: 120, height: 80)
    },
    Case(testDescription: "title and container", parts: [.text, .structure]) { shape in
      shape.title = "Renamed"
      shape.container = try Sample.identifier("system")
    },
    Case(testDescription: "fill, size and place", parts: [.style, .size, .moved]) { shape in
      shape.fill = nil
      shape.size = Size(width: 120, height: 80)
      shape.position = EditSample.position(x: 5, y: 5)
    },
  ]

  static let connectorCases: [Case<DiagramConnector>] = [
    Case(testDescription: "label", parts: .text) { $0.label = "calls" },
    Case(testDescription: "subtitle", parts: .text) { $0.subtitle = "HTTPS" },
    Case(testDescription: "line", parts: .style) { $0.line.pattern = .dashed },
    Case(testDescription: "start head", parts: .style) { $0.startHead = .open },
    Case(testDescription: "end head", parts: .style) { $0.endHead = nil },
    Case(testDescription: "badge", parts: .style) { $0.badge = badge },
    Case(testDescription: "crossed out", parts: .style) { $0.isCrossedOut = true },
    Case(testDescription: "preset name", parts: .style) { connector in
      connector.presetName = try PresetName(validating: "sync")
    },
    Case(testDescription: "from", parts: .structure) { connector in
      connector.from = try Sample.identifier("web")
    },
    Case(testDescription: "to", parts: .structure) { connector in
      connector.to = try Sample.identifier("system")
    },
    Case(testDescription: "label and line", parts: [.text, .style]) { connector in
      connector.label = "reads"
      connector.line.width = 2
    },
  ]

  static let noteCases: [Case<DiagramNote>] = [
    Case(testDescription: "text", parts: .text) { $0.text = "Rewritten" },
    Case(testDescription: "pin", parts: .structure) { note in
      note.pinnedTo = try Sample.identifier("db")
    },
    Case(testDescription: "unpinned", parts: .structure) { $0.pinnedTo = nil },
    Case(testDescription: "text, pin and place", parts: [.text, .structure, .laidOut]) { note in
      note.text = "Moved along"
      note.pinnedTo = try Sample.identifier("db")
      note.position = EditSample.position(x: 3, y: 4, isPlacedByPerson: false)
    },
  ]

  @Test(arguments: shapeCases)
  func `a changed shape field is reported under its part`(field: Case<DiagramShape>) throws {
    let before = try EditSample.diagram()
    var shape = try #require(before.shapes.first { $0.id.rawValue == "db" })
    try field.change(&shape)
    let after = try before.applying([.changeShape(shape)])

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.shapes.changed.map(\.parts) == [field.parts])
    #expect(difference.shapes.changed.map(\.after) == [shape])
  }

  @Test(arguments: connectorCases)
  func `a changed connector field is reported under its part`(
    field: Case<DiagramConnector>,
  ) throws {
    let before = try EditSample.diagram()
    var connector = try #require(before.connectors.first { $0.id.rawValue == "api--db" })
    try field.change(&connector)
    let after = try before.applying([.changeConnector(connector)])

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.connectors.changed.map(\.parts) == [field.parts])
    #expect(difference.connectors.changed.map(\.after) == [connector])
  }

  @Test(arguments: noteCases)
  func `a changed note field is reported under its part`(field: Case<DiagramNote>) throws {
    let before = try EditSample.diagram()
    var note = try #require(before.notes.first { $0.id.rawValue == "note-1" })
    try field.change(&note)
    let after = try before.applying([.changeNote(note)])

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.notes.changed.map(\.parts) == [field.parts])
    #expect(difference.notes.changed.map(\.after) == [note])
  }
}
