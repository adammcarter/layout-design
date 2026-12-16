import CoreBehaviour
import CoreGeometry
import Testing
@testable import CanvasView

/// The representable hands the canvas the armed arrow's cancel handler, and an update hands it
/// the new one, or takes it away.
@MainActor
struct SceneCanvasRepresentableArmedLinkTests {
  private static let scene = DiagramScene(
    shapes: [],
    connectors: [],
    notes: [],
    bounds: Rect(x: 0, y: 0, width: 40, height: 40),
  )

  @Test
  func `an update arms the canvas with a cancel handler, and one with none disarms it`() {
    var told = 0
    let canvas = SceneCanvasRepresentable(scene: Self.scene, zoom: nil, onPointer: nil)
      .makeCanvas()
    #expect(canvas.onCancelLink == nil)

    SceneCanvasRepresentable(
      scene: Self.scene,
      zoom: nil,
      onPointer: nil,
      onCancelLink: {
        told += 1
      },
    ).update(canvas)
    canvas.onCancelLink?()
    SceneCanvasRepresentable(scene: Self.scene, zoom: nil, onPointer: nil).update(canvas)

    #expect(told == 1)
    #expect(canvas.onCancelLink == nil)
  }
}
