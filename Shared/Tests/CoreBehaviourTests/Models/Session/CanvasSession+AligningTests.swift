import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Align: the selected shapes and notes not held by another selected item line up on one edge or
/// middle, moved as a drag moves them; nothing else moves.
struct CanvasSessionAligningTests {
  /// The batch of the align with the named items selected, and the diagram once it is saved.
  static func align(
    _ line: AlignLine,
    selecting names: [String],
    in diagram: Diagram,
  ) throws -> (edits: [DiagramEdit], after: Diagram) {
    let edits = try ArrangeSample.session(selecting: names).alignment(
      line,
      on: DragSample.scene(of: diagram),
      of: diagram,
    )
    return try (edits, diagram.applying(edits))
  }

  /// The edge or middle of the rectangle the line lines up.
  static func value(
    of line: AlignLine,
    in rect: Rect,
  ) -> Double {
    switch line {
    case .left: rect.minX
    case .centre: rect.center.x
    case .right: rect.maxX
    case .top: rect.minY
    case .middle: rect.center.y
    case .bottom: rect.maxY
    }
  }

  /// Whether the line runs down the page, lining up positions across.
  static func isAcross(_ line: AlignLine) -> Bool {
    [.left, .centre, .right].contains(line)
  }

  @Test(arguments: zip(AlignLine.allCases, [0.0, 130, 260, 0, 170, 340]))
  func `every item's edge or middle lands on the line exactly, and the other axis stays`(
    line: AlignLine,
    target: Double,
  ) throws {
    let diagram = try ArrangeSample.boxes()
    let before = ArrangeSample.places(in: diagram)

    let (edits, after) = try Self.align(line, selecting: ["p", "q", "r"], in: diagram)

    #expect(!edits.isEmpty)
    let places = ArrangeSample.places(in: after)
    for name in ["p", "q", "r"] {
      let was = try #require(before[name])
      let now = try #require(places[name])
      #expect(Self.value(of: line, in: now) == target, "\(name)")
      #expect(now.size == was.size)
      if Self.isAcross(line) {
        #expect(now.minY == was.minY, "\(name)")
      } else {
        #expect(now.minX == was.minX, "\(name)")
      }
    }
    for shape in after.shapes {
      #expect(shape.position?.isPlacedByPerson == true, "\(shape.id)")
    }
    #expect(edits.allSatisfy { edit in
      if case .move = edit {
        return true
      }
      return false
    })
  }

  @Test(arguments: [["p"], ["p", "p--q"], ["note-3"], ["inner", "x"], []])
  func `fewer than two items to align is nothing`(selected: [String]) throws {
    let diagram = try selected.contains("inner") ? DragSample.nested() : ArrangeSample.boxes()

    let (edits, _) = try Self.align(.left, selecting: selected, in: diagram)

    #expect(edits.isEmpty)
  }

  @Test
  func `already in line is nothing to save`() throws {
    let (edits, _) = try Self.align(.top, selecting: ["a", "b"], in: DragSample.placed())

    #expect(edits.isEmpty)
  }

  @Test
  func `a selected group moves as one with what it holds, and its child is not moved apart`(
  ) throws {
    let diagram = try DragSample.nested()
    let before = ArrangeSample.places(in: diagram)

    let (_, after) = try Self.align(.right, selecting: ["inner", "w"], in: diagram)
    let (_, withChild) = try Self.align(.right, selecting: ["inner", "x", "w"], in: diagram)

    let places = ArrangeSample.places(in: after)
    let inner = try #require(places["inner"])
    let wasInner = try #require(before["inner"])
    #expect(inner.maxX == 700)
    #expect(inner.minY == wasInner.minY)
    let x = try #require(places["x"])
    let wasX = try #require(before["x"])
    #expect(x.minX - inner.minX == wasX.minX - wasInner.minX)
    #expect(x.minY == wasX.minY)
    #expect(places["w"] == before["w"])
    #expect(places["y"] == before["y"])
    #expect(withChild == after)
  }

  @Test
  func `a sized group saves its own move and takes what it holds along`() throws {
    let diagram = try DragSample.nested()
    let before = ArrangeSample.places(in: diagram)

    let (_, after) = try Self.align(.bottom, selecting: ["holder", "w"], in: diagram)

    let places = ArrangeSample.places(in: after)
    let holder = try #require(places["holder"])
    let held = try #require(places["z"])
    #expect(holder.maxY == 440)
    let wasHolder = try #require(before["holder"])
    let wasHeld = try #require(before["z"])
    #expect(held.minY - holder.minY == wasHeld.minY - wasHolder.minY)
    #expect(after.shapes.first { $0.id.rawValue == "holder" }?.position?.point == holder.origin)
  }

  @Test(arguments: AlignLine.allCases)
  func `notes on a moved box travel with it, a note on a stretched arrow and the rest stay`(
    line: AlignLine,
  ) throws {
    let diagram = try ArrangeSample.boxes()
    let before = ArrangeSample.places(in: diagram)

    let (_, after) = try Self.align(line, selecting: ["p", "q"], in: diagram)

    let places = ArrangeSample.places(in: after)
    let boxQ = try #require(places["q"])
    let wasQ = try #require(before["q"])
    let card = try #require(places["note-2"])
    let wasCard = try #require(before["note-2"])
    #expect(card.minX - boxQ.minX == wasCard.minX - wasQ.minX)
    #expect(card.minY - boxQ.minY == wasCard.minY - wasQ.minY)
    #expect(places["r"] == before["r"])
    #expect(places["note-3"] == before["note-3"])
    #expect(places["note-1"] == before["note-1"])
  }

  @Test
  func `a selected note is aligned like a box`() throws {
    let diagram = try ArrangeSample.boxes()
    let before = ArrangeSample.places(in: diagram)

    let (_, after) = try Self.align(.left, selecting: ["p", "note-3"], in: diagram)

    let places = ArrangeSample.places(in: after)
    let card = try #require(places["note-3"])
    #expect(card.minX == 0)
    #expect(card.minY == before["note-3"]?.minY)
    #expect(places["p"] == before["p"])
    #expect(after.notes.first { $0.id.rawValue == "note-3" }?.position?.isPlacedByPerson == true)
  }

  @Test(arguments: [AlignLine.left, .bottom])
  func `on a diagram never dragged nothing but the selection moves, and the rest is pinned`(
    line: AlignLine,
  ) throws {
    let diagram = try DragSample.arranged()
    let before = ArrangeSample.places(in: diagram)

    let (edits, after) = try Self.align(line, selecting: ["c", "e"], in: diagram)

    let places = ArrangeSample.places(in: after)
    #expect(places["c"] != before["c"] || places["e"] != before["e"])
    for (name, place) in before where !["c", "e"].contains(name) {
      #expect(places[name] == place, "\(name)")
    }
    for edit in edits {
      guard case let .move(item, to: position) = edit else {
        Issue.record("\(edit) is not a move")
        continue
      }

      #expect(position?.isPlacedByPerson == ["c", "e"].contains(item.rawValue), "\(item)")
    }
    #expect(after.notes.allSatisfy { $0.position != nil })
  }
}
