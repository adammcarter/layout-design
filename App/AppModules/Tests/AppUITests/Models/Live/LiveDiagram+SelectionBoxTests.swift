import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import AppUI

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramSelectionBoxTests {
  /// Boxes `a` and `b` with titles, 100 by 40, a person placed 200 apart along a row.
  private static func diagram() throws -> Diagram {
    try Diagram(
      title: "Boxes",
      direction: .down,
      shapes: ["a", "b"].enumerated().map { index, name in
        try DiagramShape(
          id: ItemIdentifier(validating: name),
          form: .rectangle,
          title: "Box \(name)",
          subtitle: "",
          detail: "",
          icon: nil,
          fill: nil,
          outline: DiagramStroke(color: nil, width: 1, pattern: .solid),
          cornerRadius: 12,
          badge: nil,
          isCrossedOut: false,
          container: nil,
          position: DiagramPosition(
            point: Point(x: Double(index) * 200, y: 0),
            isPlacedByPerson: true,
          ),
          size: Size(width: 100, height: 40),
          presetName: nil,
        )
      },
      connectors: [],
      notes: [],
    )
  }

  @Test
  func `a selection box marks what it takes, saves nothing and never works the scene out again`(
  ) throws {
    let measurer = MockTextMeasurer()
    let diagram = try Self.diagram()
    let live = LiveDiagram(diagram: diagram, measurer: measurer)
    let frames = live.scene.shapes.map(\.frame)
    let measured = measurer.timesMeasured
    try #require(measured > 0)
    let end = Point(x: 50, y: 100)

    live.pointer(.pressed(point: Point(x: 150, y: 20), slop: 3, extending: false))
    live.pointer(.moved(to: Point(x: 120, y: 60)))
    live.pointer(.moved(to: end))

    #expect(live.scene.selectionBox == Rect(x: 50, y: 20, width: 100, height: 80))
    #expect(live.scene.shapes.filter(\.isSelected).map(\.id.rawValue) == ["a"])
    #expect(live.scene.shapes.map(\.frame) == frames)
    #expect(measurer.timesMeasured == measured)

    live.pointer(.released(point: end))

    #expect(live.scene.selectionBox == nil)
    #expect(live.scene.shapes.filter(\.isSelected).map(\.id.rawValue) == ["a"])
    #expect(!live.canUndo)
    #expect(!live.session.isAwaitingSave)
    #expect(live.diagram == diagram)
    #expect(measurer.timesMeasured == measured)
  }
}
