import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CorePresets
import Testing

struct DiagramScenePresetsTests {
  static let badges: [BadgePreset?] = [nil] + BadgePreset.allCases

  @Test(
    arguments: ShapePreset.allCases,
    badges,
  )
  func `every preset gives a shape with finite frames and texts inside it`(
    preset: ShapePreset,
    badge: BadgePreset?,
  ) throws {
    var shape = try preset.makeShape(
      id: Sample.identifier("a"),
      title: "Title",
      subtitle: "Subtitle",
      detail: "",
      container: nil,
    )
    badge?.apply(to: &shape)

    let scene = try Sample.sceneShape(shape)

    let frames = [scene.frame] + [scene.icon?.frame, scene.badge?.frame].compactMap(\.self)
      + scene.texts.map(\.frame)
    for frame in frames {
      #expect(Self.isFinite(frame), "\(frame)")
    }
    for text in scene.texts where text.role != .frameTitle {
      #expect(Self.contains(scene.frame, text.frame), "\(text)")
    }
    #expect((scene.badge != nil) == (badge != nil))
  }

  private static func isFinite(_ rect: Rect) -> Bool {
    [rect.minX, rect.minY, rect.size.width, rect.size.height].allSatisfy(\.isFinite)
  }

  private static func contains(
    _ outer: Rect,
    _ inner: Rect,
  ) -> Bool {
    outer.contains(inner.origin) && outer.contains(Point(x: inner.maxX, y: inner.maxY))
  }
}
