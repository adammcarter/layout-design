import CoreBehaviour
import CoreGeometry
import Testing

struct DiagramSceneSelectionBoxTests {
  /// Two boxes, their bounds from (0, 0) to (300, 40).
  private static func scene() throws -> DiagramScene {
    try Sample.plainScene([
      Sample.plainShape("a", frame: Rect(x: 0, y: 0, width: 100, height: 40)),
      Sample.plainShape("b", frame: Rect(x: 200, y: 0, width: 100, height: 40)),
    ])
  }

  @Test(
    arguments: [
      Rect(x: 50, y: 10, width: 100, height: 20),
      Rect(x: -400, y: -300, width: 450, height: 320),
      Rect(x: 250, y: 30, width: 900, height: 700),
    ],
  )
  func `showing a selection box keeps the bounds, even when it reaches past them`(
    box: Rect,
  ) throws {
    let scene = try Self.scene()

    let shown = scene.showing(selectionBox: box)

    #expect(shown.selectionBox == box)
    #expect(shown.bounds == scene.bounds)
    #expect(shown.shapes == scene.shapes)
  }

  @Test
  func `a scene shows no selection box until one is given, and none once it is taken away`(
  ) throws {
    let scene = try Self.scene()

    let shown = scene.showing(selectionBox: Rect(x: 0, y: 0, width: 10, height: 10))

    #expect(scene.selectionBox == nil)
    #expect(shown.showing(selectionBox: nil) == scene)
  }
}
