import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct DiagramSceneLinkingTests {
  @Test
  func `showing an arrow being drawn changes no bounds, and showing none takes it away`() throws {
    let scene = try DragSample.scene(of: LinkSample.boxes())
    let link = try SceneLink(
      start: Point(x: 318, y: 150),
      end: Point(x: 5000, y: -900),
      target: Sample.identifier("b"),
    )

    let shown = scene.showing(link: link)
    let cleared = shown.showing(link: nil)

    #expect(shown.link == link)
    #expect(shown.bounds == scene.bounds)
    #expect(cleared == scene)
  }
}
