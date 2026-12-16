import CoreBehaviour
import CoreGeometry
import Testing

struct DiagramSceneGuidesTests {
  /// Two boxes, their bounds from (0, 0) to (300, 40).
  private static func scene() throws -> DiagramScene {
    try Sample.plainScene([
      Sample.plainShape("a", frame: Rect(x: 0, y: 0, width: 100, height: 40)),
      Sample.plainShape("b", frame: Rect(x: 200, y: 0, width: 100, height: 40)),
    ])
  }

  @Test
  func `showing guides keeps the bounds, even when they reach past them`() throws {
    let scene = try Self.scene()
    let guides = [
      SceneGuide(start: Point(x: 0, y: -500), end: Point(x: 0, y: 40)),
      SceneGuide(start: Point(x: -80, y: 20), end: Point(x: 900, y: 20)),
    ]

    let shown = scene.showing(guides: guides)

    #expect(shown.guides == guides)
    #expect(shown.bounds == scene.bounds)
    #expect(shown.shapes == scene.shapes)
  }

  @Test
  func `a scene shows no guides until they are given, and none once they are taken away`(
  ) throws {
    let scene = try Self.scene()

    let shown = scene.showing(guides: [SceneGuide(start: .zero, end: Point(x: 0, y: 10))])

    #expect(scene.guides.isEmpty)
    #expect(shown.showing(guides: []) == scene)
  }
}
