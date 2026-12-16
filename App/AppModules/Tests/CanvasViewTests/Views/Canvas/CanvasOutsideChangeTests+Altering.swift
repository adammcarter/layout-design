import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A change from outside that adds and removes nothing but alters a box cross-fades it, and one
/// landing while another plays waits, then cross-fades it from what is drawn.
extension CanvasOutsideChangeTests {
  /// Changes from outside that add and remove nothing but alter box `a`, by what they do.
  nonisolated static let altering: [(String, @Sendable (Diagram) throws -> Diagram)] = [
    ("a renamed box", { diagram in
      var box = try #require(diagram.shapes.first { $0.id.rawValue == "a" })
      box.title = "Renamed"
      return try diagram.applying([.changeShape(box)])
    }),
    ("a moved box", { diagram in
      try diagram.applying([.move(
        ItemIdentifier(validating: "a"),
        to: DiagramPosition(point: Point(x: 100, y: 100), isPlacedByPerson: true),
      )])
    }),
  ]

  @Test(arguments: altering)
  func `a change that only alters a box cross-fades it, with nothing arriving`(
    name _: String,
    change: @Sendable (Diagram) throws -> Diagram,
  ) throws {
    let stage = try ArrivalStage()
    let before = try ArrivalStage.diagram()

    let scene = try stage.view.land(from: before, to: change(before), number: 1)

    #expect(stage.view.scene == scene)
    #expect(stage.looks.isEmpty)
    #expect(try stage.view.drawing.changing?.progress == [ItemIdentifier(validating: "a"): 0])
    #expect(stage.arrival.isHolding)
    #expect(!stage.view.isGliding)
    stage.arrival.end()
    #expect(stage.view.drawing.changing == nil)
    #expect(!stage.arrival.isHolding)
    stage.close()
  }

  @Test(arguments: altering)
  func `a change that only alters a box waits while one plays, then cross-fades it`(
    name _: String,
    change: @Sendable (Diagram) throws -> Diagram,
  ) throws {
    let stage = try ArrivalStage()
    let first = try ArrivalStage.diagram(adding: ["new": Point(x: 500, y: 100)])
    let firstScene = try stage.view.land(from: ArrivalStage.diagram(), to: first, number: 1)
    stage.glide.end()
    stage.arrival.move(to: 0.125)

    let second = try stage.view.land(from: first, to: change(first), number: 2)

    #expect(stage.view.scene == firstScene)
    #expect(stage.view.drawing.changing == nil)
    stage.arrival.end()
    #expect(stage.view.scene == second)
    #expect(stage.looks.isEmpty)
    #expect(try stage.view.drawing.changing?.progress == [ItemIdentifier(validating: "a"): 0])
    #expect(stage.arrival.isHolding)
    stage.arrival.move(to: 0.125)
    let midway = try stage.view.drawing.changing?.progress[ItemIdentifier(validating: "a")]
    #expect(abs((midway ?? 0) - 0.5) < 0.001, "\(String(describing: midway))")
    stage.arrival.end()
    #expect(stage.view.drawing.changing == nil)
    #expect(!stage.arrival.isHolding)
    stage.close()
  }

  /// Box `a` turned into a group: a frame, which alone may hold other boxes.
  private nonisolated static func framing(_ diagram: Diagram) throws -> DiagramEdit {
    var group = try #require(diagram.shapes.first { $0.id.rawValue == "a" })
    group.form = .frame
    return .changeShape(group)
  }

  /// Changes from outside that make box `a` a group under its own identifier, in one change,
  /// by what it then holds.
  nonisolated static let grouping: [(String, @Sendable (Diagram) throws -> Diagram)] = [
    ("a new box put inside it", { diagram in
      var inner = try #require(diagram.shapes.first { $0.id.rawValue == "c" })
      inner.id = try ItemIdentifier(validating: "inner")
      inner.container = try ItemIdentifier(validating: "a")
      inner.position = DiagramPosition(point: Point(x: 20, y: 60), isPlacedByPerson: true)
      return try diagram.applying([framing(diagram), .addShape(inner)])
    }),
    ("a box already there moved into it", { diagram in
      var member = try #require(diagram.shapes.first { $0.id.rawValue == "c" })
      member.container = try ItemIdentifier(validating: "a")
      return try diagram.applying([framing(diagram), .changeShape(member)])
    }),
  ]

  @Test(arguments: grouping)
  func `a box that becomes a group cross-fades to its frame while what it holds arrives`(
    name: String,
    change: @Sendable (Diagram) throws -> Diagram,
  ) throws {
    let stage = try ArrivalStage()
    let before = try ArrivalStage.diagram()
    let box = try ItemIdentifier(validating: "a")

    let scene = try stage.view.land(from: before, to: change(before), number: 1)

    let group = try #require(scene.shapes.first { $0.id == box })
    #expect(group.form == .frame, "\(name)")
    #expect(stage.view.drawing.changing?.progress[box] == 0, "\(name)")
    #expect(try stage.look(of: "inner")?.opacity ?? 0 == 0, "\(name)")
    stage.arrival.move(to: 0.125)
    let midway = stage.view.drawing.changing?.progress[box]
    #expect(abs((midway ?? 0) - 0.5) < 0.001, "\(name) \(String(describing: midway))")
    let inner = try stage.look(of: "inner")?.opacity ?? 0
    let arrives = name == "a new box put inside it"
    #expect(arrives ? abs(inner - 0.68464) < 0.001 : inner == 0, "\(name) \(inner)")
    stage.arrival.end()
    #expect(stage.view.scene == scene)
    #expect(stage.looks.isEmpty)
    #expect(stage.view.drawing.changing == nil)
    #expect(stage.view.motions.isEmpty)
    #expect(!stage.arrival.isHolding)
    stage.close()
  }
}
