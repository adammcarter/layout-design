import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Foundation
import Testing
@testable import AppUI

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramTests {
  /// A box with a title, so working out a scene measures text, 100 by 40 at the point.
  private static func box(
    _ id: String,
    x: Double,
  ) throws -> DiagramShape {
    try DiagramShape(
      id: ItemIdentifier(validating: id),
      form: .rectangle,
      title: "Box \(id)",
      subtitle: "",
      detail: "",
      icon: nil,
      fill: nil,
      outline: DiagramStroke(color: nil, width: 1, pattern: .solid),
      cornerRadius: 12,
      badge: nil,
      isCrossedOut: false,
      container: nil,
      position: DiagramPosition(point: Point(x: x, y: 0), isPlacedByPerson: true),
      size: Size(width: 100, height: 40),
      presetName: nil,
    )
  }

  /// A diagram of the boxes, 200 apart along a row.
  private static func diagram(boxes names: [String]) throws -> Diagram {
    try Diagram(
      title: "Boxes",
      direction: .down,
      shapes: names.enumerated().map { index, name in
        try box(name, x: Double(index) * 200)
      },
      connectors: [],
      notes: [],
    )
  }

  /// A click on the named shape, in the middle of where the window draws it.
  private static func click(
    _ name: String,
    in live: LiveDiagram,
    extending: Bool = false,
  ) throws {
    let shape = try #require(
      live.scene.shapes.first { shape in
        shape.id.rawValue == name
      },
    )
    let middle = shape.frame.center
    live.pointer(.pressed(point: middle, slop: 3, extending: extending))
    live.pointer(.released(point: middle))
  }

  private static func selected(in live: LiveDiagram) -> [String] {
    live.scene.shapes.filter(\.isSelected).map(\.id.rawValue)
  }

  /// The window loads a new document object holding the diagram, as the system hands over
  /// when it reads the file again.
  private static func reload(
    _ diagram: Diagram,
    in live: LiveDiagram,
  ) {
    live.load(DiagramDocument(diagram: diagram), undoManager: UndoManager(), isEditable: true)
  }

  @Test
  func `making a window's diagram measures nothing until its scene is read`() throws {
    let measurer = MockTextMeasurer()

    let live = try LiveDiagram(diagram: Self.diagram(boxes: ["a", "b"]), measurer: measurer)
    #expect(measurer.timesMeasured == 0)

    _ = live.scene
    #expect(measurer.timesMeasured > 0)
  }

  @Test
  func `the scene is worked out once and kept while the diagram stays the same`() throws {
    let measurer = MockTextMeasurer()
    let diagram = try Self.diagram(boxes: ["a", "b"])
    let live = LiveDiagram(diagram: diagram, measurer: measurer)
    let first = live.scene
    let measured = measurer.timesMeasured

    Self.reload(diagram, in: live)

    #expect(live.scene == first)
    #expect(measurer.timesMeasured == measured)
  }

  @Test
  func `a different diagram is worked out again when the scene is next read`() throws {
    let measurer = MockTextMeasurer()
    let live = try LiveDiagram(diagram: Self.diagram(boxes: ["a", "b"]), measurer: measurer)
    _ = live.scene
    let measured = measurer.timesMeasured

    try Self.reload(Self.diagram(boxes: ["a", "b", "c"]), in: live)

    #expect(live.scene.shapes.map(\.id.rawValue) == ["a", "b", "c"])
    #expect(measurer.timesMeasured > measured)
  }

  @Test
  func `a click marks the shape selected in the scene without working the scene out again`(
  ) throws {
    let measurer = MockTextMeasurer()
    let live = try LiveDiagram(diagram: Self.diagram(boxes: ["a", "b"]), measurer: measurer)
    _ = live.scene
    let measured = measurer.timesMeasured
    try #require(measured > 0)

    try Self.click("a", in: live)
    try Self.click("b", in: live, extending: true)

    #expect(Self.selected(in: live) == ["a", "b"])
    #expect(measurer.timesMeasured == measured)
  }

  @Test
  func `a new document's diagram is worked out again, with the selection still marked`(
  ) throws {
    let inFile = try Self.diagram(boxes: ["a", "b"])
    let measurer = MockTextMeasurer()
    let live = LiveDiagram(diagram: inFile, measurer: measurer)
    try Self.click("b", in: live)
    _ = live.scene
    let measured = measurer.timesMeasured

    let changed = try Self.diagram(boxes: ["a", "b", "c"])
    Self.reload(changed, in: live)

    #expect(live.diagram == changed)
    #expect(live.scene.shapes.map(\.id.rawValue) == ["a", "b", "c"])
    #expect(measurer.timesMeasured > measured)
    #expect(Self.selected(in: live) == ["b"])
  }

  @Test
  func `a shape a new document no longer has leaves the selection, and the others stay`(
  ) throws {
    let inFile = try Self.diagram(boxes: ["a", "b"])
    let live = LiveDiagram(diagram: inFile, measurer: MockTextMeasurer())
    try Self.click("a", in: live)
    try Self.click("b", in: live, extending: true)

    let onlyB = try Diagram(
      title: "Boxes",
      direction: .down,
      shapes: [Self.box("b", x: 200)],
      connectors: [],
      notes: [],
    )
    Self.reload(onlyB, in: live)

    #expect(try live.session.selection == [ItemIdentifier(validating: "b")])
    #expect(Self.selected(in: live) == ["b"])
  }
}
