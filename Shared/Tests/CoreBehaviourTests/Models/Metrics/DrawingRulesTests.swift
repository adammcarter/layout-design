import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct DrawingRulesTests {
  @Test
  func `an icon has no colour when its shape stores no outline colour`() throws {
    var shape = try Sample.shape("a", icon: .hexagon, at: .zero)
    shape.outline.color = nil

    let icon = try #require(Sample.sceneShape(shape).icon)

    #expect(icon.color == nil)
  }

  @Test
  func `an icon is drawn in the stored outline colour at full opacity`() throws {
    let shape = try Sample.shape("a", icon: .hexagon, at: .zero)

    let icon = try #require(Sample.sceneShape(shape).icon)

    var expected = Sample.outline.color
    expected?.opacity = 1
    #expect(icon.color == expected)
  }

  @Test(arguments: [LinePattern.solid, .dashed, .dotted])
  func `the stored outline is drawn`(pattern: LinePattern) throws {
    var shape = try Sample.shape("a", subtitle: "de", at: .zero)
    shape.outline.pattern = pattern

    let scene = try Sample.sceneShape(shape)

    #expect(scene.outline == shape.outline)
  }

  @Test
  func `the stored fill is drawn untouched under every rule`() throws {
    let shape = try Sample.shape("a", icon: .cloud, at: .zero)

    #expect(try Sample.sceneShape(shape).fill == Sample.fill)
  }
}
