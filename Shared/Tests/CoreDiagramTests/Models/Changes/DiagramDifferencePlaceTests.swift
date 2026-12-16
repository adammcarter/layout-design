import CoreDiagram
import CoreGeometry
import Testing

/// A change of position is a person's move only when the new position is placed by a person
/// at a point the item was not at; every other change of position is layout, which a caller
/// may ignore.
struct DiagramDifferencePlaceTests {
  /// A position before and after, and the part the change reads as; none when equal.
  struct Transition: Sendable, CustomTestStringConvertible {
    let testDescription: String
    let before: DiagramPosition?
    let after: DiagramPosition?
    let parts: ChangedParts
  }

  static let here = EditSample.position(x: 10, y: 10)
  static let there = EditSample.position(x: 50, y: 10)
  static let laidHere = EditSample.position(x: 10, y: 10, isPlacedByPerson: false)
  static let laidThere = EditSample.position(x: 50, y: 10, isPlacedByPerson: false)

  static let transitions = [
    Transition(testDescription: "none to a person's", before: nil, after: here, parts: .moved),
    Transition(testDescription: "none to layout's", before: nil, after: laidHere, parts: .laidOut),
    Transition(testDescription: "a person's to none", before: here, after: nil, parts: .laidOut),
    Transition(testDescription: "layout's to none", before: laidHere, after: nil, parts: .laidOut),
    Transition(
      testDescription: "a person's to another point",
      before: here,
      after: there,
      parts: .moved,
    ),
    Transition(
      testDescription: "layout's to a person's at another point",
      before: laidHere,
      after: there,
      parts: .moved,
    ),
    Transition(
      testDescription: "layout's to a person's at the same point",
      before: laidHere,
      after: here,
      parts: .laidOut,
    ),
    Transition(
      testDescription: "a person's to layout's at the same point",
      before: here,
      after: laidHere,
      parts: .laidOut,
    ),
    Transition(
      testDescription: "a person's to layout's at another point",
      before: here,
      after: laidThere,
      parts: .laidOut,
    ),
    Transition(
      testDescription: "layout's to another point",
      before: laidHere,
      after: laidThere,
      parts: .laidOut,
    ),
    Transition(testDescription: "a person's kept", before: here, after: here, parts: []),
  ]

  @Test(arguments: transitions, ["db", "note-3"])
  func `a change of position reads as a person's move or as layout`(
    transition: Transition,
    item: String,
  ) throws {
    let identifier = try Sample.identifier(item)
    let before = try EditSample.diagram().applying([.move(identifier, to: transition.before)])
    let after = try before.applying([.move(identifier, to: transition.after)])

    let difference = DiagramDifference(from: before, to: after)

    let parts = difference.shapes.changed.map(\.parts) + difference.notes.changed.map(\.parts)
    #expect(parts == (transition.parts.isEmpty ? [] : [transition.parts]))
    #expect(difference.isEmpty == transition.parts.isEmpty)
    #expect(difference.isNoticeable == (transition.parts == .moved))
  }

  @Test
  func `layout beside a real change keeps the difference noticeable`() throws {
    let before = try EditSample.diagram()
    let after = try before.applying([
      .move(Sample.identifier("db"), to: Self.laidThere),
      .move(Sample.identifier("note-3"), to: Self.laidHere),
      .resize(Sample.identifier("web"), to: Size(width: 100, height: 60)),
    ])

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.shapes.changed.map(\.parts) == [.size, .laidOut])
    #expect(difference.notes.changed.map(\.parts) == [.laidOut])
    #expect(difference.isNoticeable)
  }
}
