import CanvasRender
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A change from outside carries the owner of each item's change, says which items it touched,
/// and keeps each item's newest owner when two changes fold.
@MainActor
struct OutsideChangeOwnersTests {
  private static let first = ChangeOwner(agent: "a", name: "Claude Code", color: .purple)
  private static let second = ChangeOwner(agent: "b", name: "Claude Code 2", color: .orange)

  private static func id(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  @Test
  func `a change touches what it added and removed, and carries the owners given`() throws {
    let before = try ArrivalStage.diagram()
    let after = try ArrivalStage.diagram(adding: ["new": Point(x: 500, y: 0)])
      .applying([.remove(Self.id("c"))])

    let change = try OutsideChange(number: 1, from: before, to: after)
      .owned(by: [Self.id("new"): Self.first])

    #expect(try change.touched == [Self.id("new"), Self.id("c")])
    #expect(try change.owners == [Self.id("new"): Self.first])
  }

  @Test
  func `a fold keeps each item's newest owner`() throws {
    let base = try ArrivalStage.diagram()
    let one = try ArrivalStage.diagram(adding: ["one": Point(x: 500, y: 0)])
    let two = try ArrivalStage.diagram(adding: [
      "one": Point(x: 500, y: 0),
      "two": Point(x: 500, y: 200),
    ])
    let older = try OutsideChange(number: 1, from: base, to: one)
      .owned(by: [Self.id("one"): Self.first, Self.id("a"): Self.first])
    let newer = try OutsideChange(number: 2, from: one, to: two)
      .owned(by: [Self.id("two"): Self.second, Self.id("a"): Self.second])

    let folded = older.folding(newer)

    #expect(try folded.owners == [
      Self.id("one"): Self.first,
      Self.id("two"): Self.second,
      Self.id("a"): Self.second,
    ])
  }
}
