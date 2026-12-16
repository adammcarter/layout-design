import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

@MainActor
struct SceneCanvasRepresentableTests {
  private static let scene = DiagramScene(
    shapes: [],
    connectors: [],
    notes: [],
    bounds: Rect(x: 0, y: 0, width: 40, height: 40),
  )

  @Test
  func `the canvas it makes tells its pointer handler`() {
    var told: [String] = []
    let representable = SceneCanvasRepresentable(scene: Self.scene, zoom: nil) { _ in
      told.append("first")
    }

    let canvas = representable.makeCanvas()
    canvas.onPointer?(.moved(to: .zero))

    #expect(told == ["first"])
  }

  @Test
  func `the canvas it makes tells its text edit handler, and an update hands it the new one`() {
    var told: [String] = []
    let first = SceneCanvasRepresentable(
      scene: Self.scene,
      zoom: nil,
      onPointer: nil,
      onTextEdit: { _ in
        told.append("first")
      },
    )
    let second = SceneCanvasRepresentable(
      scene: Self.scene,
      zoom: nil,
      onPointer: nil,
      onTextEdit: { _ in
        told.append("second")
      },
    )

    let canvas = first.makeCanvas()
    canvas.onTextEdit?(.cancelled)
    second.update(canvas)
    canvas.onTextEdit?(.cancelled)

    #expect(told == ["first", "second"])
  }

  @Test
  func `the canvas it makes asks its editing value, and an update hands it the new one`() {
    let first = RecordingCanvasEditing()
    let second = RecordingCanvasEditing()
    let canvas = SceneCanvasRepresentable(
      scene: Self.scene,
      zoom: nil,
      onPointer: nil,
      editing: first,
    ).makeCanvas()
    #expect(canvas.editing === first)

    SceneCanvasRepresentable(scene: Self.scene, zoom: nil, onPointer: nil, editing: second)
      .update(canvas)

    #expect(canvas.editing === second)
  }

  @Test
  func `the canvas it makes draws with its pictures, and an update hands it the new ones`(
  ) throws {
    let identifier = try ItemIdentifier(validating: "f")
    let first = [identifier: FigurePicture.failed("first")]
    let second = [identifier: FigurePicture.pending]
    let canvas = SceneCanvasRepresentable(
      scene: Self.scene,
      zoom: nil,
      onPointer: nil,
      pictures: first,
    ).makeCanvas()
    #expect(canvas.drawing.pictures == first)

    SceneCanvasRepresentable(scene: Self.scene, zoom: nil, onPointer: nil, pictures: second)
      .update(canvas)

    #expect(canvas.drawing.pictures == second)
  }

  @Test
  func `an update hands the canvas the new pointer handler in place of the old`() {
    var told: [String] = []
    let first = SceneCanvasRepresentable(scene: Self.scene, zoom: nil) { _ in
      told.append("first")
    }
    let second = SceneCanvasRepresentable(scene: Self.scene, zoom: nil) { _ in
      told.append("second")
    }
    let canvas = first.makeCanvas()

    second.update(canvas)
    canvas.onPointer?(.moved(to: .zero))

    #expect(told == ["second"])
  }

  @Test
  func `a change from outside the canvas was made with plays nothing, and a new one lands`(
  ) throws {
    let base = try ArrivalStage.diagram()
    let added = try ArrivalStage.diagram(adding: ["new": Point(x: 500, y: 100)])
    let more = try ArrivalStage.diagram(adding: [
      "new": Point(x: 500, y: 100),
      "more": Point(x: 500, y: 300),
    ])
    let addedScene = DiagramScene(diagram: added, measurer: CoreTextMeasurer())
    let moreScene = DiagramScene(diagram: more, measurer: CoreTextMeasurer())
    let made = OutsideChange(number: 1, from: base, to: added)
    let stage = try ArrivalStage(added)
    let canvas = SceneCanvasRepresentable(
      scene: addedScene,
      outsideChange: made,
      zoom: nil,
      onPointer: nil,
    ).makeCanvas()
    stage.window.contentView = canvas
    canvas.arrivalPlayer = stage.view.arrivalPlayer
    canvas.glidePlayer = stage.view.glidePlayer
    canvas.isWindowSeen = { _ in
      true
    }
    canvas.setFrameSize(ArrivalStage.size)

    SceneCanvasRepresentable(scene: addedScene, outsideChange: made, zoom: nil, onPointer: nil)
      .update(canvas)
    #expect(canvas.drawing.looks.isEmpty)
    #expect(!stage.arrival.isHolding)

    SceneCanvasRepresentable(
      scene: moreScene,
      outsideChange: OutsideChange(number: 2, from: added, to: more),
      zoom: nil,
      onPointer: nil,
    ).update(canvas)
    stage.glide.end()
    canvas.drawing.drawFrame()

    #expect(canvas.scene == moreScene)
    #expect(try canvas.drawing.looks[ItemIdentifier(validating: "more")]?.opacity == 0)
    #expect(stage.arrival.isHolding)
    stage.close()
  }
}
