import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct DiagramSceneTests {
  @Test
  func `an empty diagram gives no shapes and no bounds`() {
    let scene = DiagramScene(
      diagram: Diagram(title: "Empty", direction: .down),
      measurer: FixedWidthMeasurer(),
    )

    #expect(scene.shapes.isEmpty)
    #expect(scene.bounds == nil)
  }

  @Test
  func `bounds is the union of every shape and badge`() throws {
    var badged = try Sample.shape("a", at: Point(x: 0, y: 0), size: Size(width: 100, height: 50))
    badged.badge = DiagramBadge(text: "NEW", color: Sample.fill)
    let other = try Sample.shape("b", at: Point(x: 200, y: 100), size: Size(width: 50, height: 50))

    let scene = try Sample.scene([badged, other])

    #expect(scene.bounds == Rect(x: 0, y: -13, width: 250, height: 163))
  }

  @Test
  func `bounds without badges is the union of the shapes`() throws {
    let scene = try Sample.scene([
      Sample.shape("a", at: Point(x: -10, y: 5), size: Size(width: 50, height: 50)),
      Sample.shape("b", at: Point(x: 30, y: 80), size: Size(width: 100, height: 40)),
    ])

    #expect(scene.bounds == Rect(x: -10, y: 5, width: 140, height: 115))
  }

  @Test
  func `frames are drawn first, outermost first, then the rest in diagram order`() throws {
    let scene = try Sample.scene([
      Sample.shape(
        "a",
        at: Point(x: 100, y: 100),
        size: Size(width: 50, height: 40),
        container: "inner",
      ),
      Sample.shape("inner", form: .frame, container: "outer"),
      Sample.shape("b", at: Point(x: 400, y: 100)),
      Sample.shape("outer", form: .frame),
      Sample.shape("solo", form: .frame, at: Point(x: 600, y: 0)),
    ])

    #expect(scene.shapes.map(\.id.rawValue) == ["outer", "solo", "inner", "a", "b"])
  }
}
