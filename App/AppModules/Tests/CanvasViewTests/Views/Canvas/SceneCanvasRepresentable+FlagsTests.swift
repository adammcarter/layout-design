import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// The agents' flags reach the drawing the canvas makes, and each update hands over the new ones.
@MainActor
struct SceneCanvasRepresentableFlagsTests {
  private static let scene = DiagramScene(
    shapes: [],
    connectors: [],
    notes: [],
    bounds: Rect(x: 0, y: 0, width: 40, height: 40),
  )

  @Test
  func `the canvas it makes draws the flags, and an update hands it the new ones`() throws {
    let flag = try AgentFlag(
      agent: "agent-1",
      name: "Claude Code",
      color: .teal,
      items: [ItemIdentifier(validating: "box")],
    )

    let canvas = SceneCanvasRepresentable(
      scene: Self.scene,
      zoom: nil,
      onPointer: nil,
      flags: [flag],
    )
    .makeCanvas()
    #expect(canvas.drawing.flags == [flag])

    SceneCanvasRepresentable(scene: Self.scene, zoom: nil, onPointer: nil).update(canvas)

    #expect(canvas.drawing.flags.isEmpty)
  }
}
