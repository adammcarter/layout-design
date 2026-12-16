import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A card a change takes away leaves with the picture it was last drawn with.
extension CanvasLeavingTests {
  @Test
  func `a removed card keeps the picture it was last drawn with, though the window drops it`(
  ) throws {
    let base = try Self.diagram()
    let figure = try DiagramFigure(
      id: Self.identifier("fig"),
      title: "",
      notation: FigureNotation(validating: "mermaid"),
      source: "graph TD; a --> b",
      position: DiagramPosition(point: Point(x: 450, y: 100), isPlacedByPerson: true),
      size: Size(width: 200, height: 120),
    )
    let shown = try base.applying([.addFigure(figure)])
    let stage = try Stage(shown)
    let picture = try FigurePicture.drawn(FigurePDFPage.solid(width: 80, height: 80))
    stage.view.drawing.pictures = [figure.id: picture]

    stage.view.land(from: shown, to: base, number: 1)
    stage.view.drawing.pictures = [:]

    #expect(stage.view.drawing.leaving.pictures[figure.id] == picture)
    #expect(try Self.isShrinking(stage.leavingLook(of: "fig"), leaving: 1))
    stage.close()
  }

  @Test
  func `a card removed by a waiting change keeps its picture when the window dropped it first`(
  ) throws {
    let base = try Self.diagram()
    let figure = try DiagramFigure(
      id: Self.identifier("fig"),
      title: "",
      notation: FigureNotation(validating: "mermaid"),
      source: "graph TD; a --> b",
      position: DiagramPosition(point: Point(x: 450, y: 100), isPlacedByPerson: true),
      size: Size(width: 200, height: 120),
    )
    let shown = try base.applying([.addFigure(figure)])
    let added = try shown.applying([
      .addShape(DragStage.boxes(["new": Point(x: 500, y: 400)]).shapes[0]),
    ])
    let stage = try Stage(shown)
    let picture = try FigurePicture.drawn(FigurePDFPage.solid(width: 80, height: 80))
    stage.view.drawing.pictures = [figure.id: picture]
    stage.view.land(from: shown, to: added, number: 1)
    stage.glide.end()
    stage.arrival.move(to: 0.125)

    try stage.view.land(from: added, to: added.applying([.remove(figure.id)]), number: 2)
    stage.view.drawing.pictures = [:]
    stage.arrival.end()

    #expect(try Self.isShrinking(stage.leavingLook(of: "fig"), leaving: 1))
    #expect(stage.view.drawing.leaving.pictures[figure.id] == picture)
    stage.close()
  }
}
