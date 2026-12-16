import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing
@testable import CanvasView

struct DiagramCanvasTests {
  @Test
  func `the canvas is the scene's bounds with a 40-point margin all round`() {
    let scene = DiagramScene(
      shapes: [],
      connectors: [],
      notes: [],
      bounds: Rect(x: -30, y: 12, width: 250, height: 90),
    )

    #expect(DiagramCanvas.contentSize(of: scene) == CGSize(width: 330, height: 170))
  }

  @Test
  @MainActor
  func `the canvas hands the window's diagram to the view it hosts`() throws {
    let editing = RecordingCanvasEditing()
    let scene = DiagramScene(shapes: [], connectors: [], notes: [], bounds: nil)

    let hosted = try #require(
      DiagramCanvas(scene: scene, editing: editing).body as? SceneCanvasRepresentable,
    )

    #expect(hosted.editing === editing)
  }

  @Test
  @MainActor
  func `the canvas hands the figures' pictures to the view it hosts`() throws {
    let scene = DiagramScene(shapes: [], connectors: [], notes: [], bounds: nil)
    let pictures = try [ItemIdentifier(validating: "f"): FigurePicture.failed("No picture")]

    let hosted = try #require(
      DiagramCanvas(scene: scene, pictures: pictures).body as? SceneCanvasRepresentable,
    )

    #expect(hosted.pictures == pictures)
  }

  @Test
  @MainActor
  func `the canvas hands the change from outside to the view it hosts, with its scene`(
  ) throws {
    let before = Diagram(title: "Before", direction: .down)
    let after = Diagram(title: "After", direction: .down)
    let scene = DiagramScene(diagram: after, measurer: CoreTextMeasurer())
    let change = OutsideChange(number: 3, from: before, to: after)

    let hosted = try #require(
      DiagramCanvas(scene: scene, outsideChange: change).body as? SceneCanvasRepresentable,
    )

    #expect(hosted.outsideChange == change)
    #expect(hosted.scene == scene)
  }

  @Test
  func `an empty scene gives a small blank canvas`() {
    let scene = DiagramScene(shapes: [], connectors: [], notes: [], bounds: nil)

    #expect(DiagramCanvas.contentSize(of: scene) == CGSize(width: 80, height: 80))
  }
}
