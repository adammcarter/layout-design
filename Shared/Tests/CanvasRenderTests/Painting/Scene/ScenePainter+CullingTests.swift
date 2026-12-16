import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// Told the rectangles being drawn, the painter paints only the items whose painted area can
/// touch one, and the picture inside them is pixel for pixel what painting everything gives:
/// through boxes, connectors, labels, a note's shadow, a change ring and the marks, at its look,
/// cross-fading, at 1x and 2x.
struct ScenePainterCullingTests {
  private typealias Sample = MotionSample

  /// How the busy scene is painted.
  enum Way: String, CaseIterable, Sendable {
    case plain
    case looks
    case crossFade
  }

  /// The sample, `a` selected, before and after `lone` is renamed.
  private static func scenes() throws -> (before: DiagramScene, after: DiagramScene) {
    let diagram = try Sample.diagram()
    var lone = try #require(diagram.shapes.first { shape in
      shape.id.rawValue == "lone"
    })
    lone.title = "A far longer name"
    var before = Sample.scene(diagram)
    var after = try Sample.scene(diagram.applying([.changeShape(lone)]))
    before.shapes[0].isSelected = true
    after.shapes[0].isSelected = true
    return (before, after)
  }

  private static func id(_ name: String) throws -> ItemIdentifier {
    try Sample.identifier(name)
  }

  /// Rectangles of the scene, in its own units, that cut through its items and marks.
  private static func cuts(of scene: DiagramScene) throws -> [CGRect] {
    let frames = scene.shapes.map(\.frame.cgRect) + scene.notes.map(\.frame.cgRect)
    let label = try #require(scene.connectors.compactMap(\.label).first).frame.cgRect
    var cuts = frames.flatMap { frame in
      [
        CGRect(x: frame.midX, y: frame.minY - 12, width: frame.width, height: frame.height / 2),
        CGRect(x: frame.maxX - 2, y: frame.midY, width: 9, height: 30),
      ]
    }
    cuts.append(label.insetBy(dx: 5, dy: 2))
    cuts.append(CanvasArea.rect(around: scene).insetBy(dx: 37.3, dy: 11.7))
    cuts.append(CGRect(x: -500, y: -500, width: 100, height: 100))
    return cuts
  }

  private static func picture(
    _ scenes: (before: DiagramScene, after: DiagramScene),
    way: Way,
    scale: Double,
    clip rect: CGRect,
    painter: ScenePainter,
  ) throws -> Bitmap {
    let area = CanvasArea.rect(around: scenes.after)
    var bitmap = Bitmap(width: Int(area.width * scale), height: Int(area.height * scale))
    let lone = try id("lone")
    let looks = try [lone: ItemLook(opacity: 0.6, scale: 0.92), id("a--b"): ItemLook(
      opacity: 1,
      scale: 1,
      drawn: 0.5,
      labelOpacity: 0.3,
    )]
    try bitmap.drawFlipped { context in
      context.scaleBy(x: scale, y: scale)
      context.clip(to: rect.offsetBy(dx: -area.minX, dy: -area.minY))
      painter.paintCanvas(
        scenes.after,
        in: context,
        looks: way == .looks ? looks : [:],
        changing: way == .crossFade
          ? ChangingLooks(before: scenes.before, progress: [lone: 0.4], rings: [lone: 1])
          : nil,
      )
    }
    return bitmap
  }

  @Test(arguments: Way.allCases, [1.0, 2])
  func `painting only what touches the rectangle drawn is painting everything there`(
    way: Way,
    scale: Double,
  ) throws {
    let scenes = try Self.scenes()
    let painter = ScenePainter(appearance: .light, zoom: 1)

    for cut in try Self.cuts(of: scenes.after) {
      let whole = try Self.picture(scenes, way: way, scale: scale, clip: cut, painter: painter)
      let culled = try Self.picture(
        scenes,
        way: way,
        scale: scale,
        clip: cut,
        painter: painter.drawing(only: [cut]),
      )
      #expect(culled.bytes == whole.bytes, "\(cut)")
    }
  }

  @Test
  func `painting only what touches the rectangles drawn paints fewer items, and says how many`(
  ) throws {
    let scene = try Self.scenes().after
    let box = try #require(scene.shapes.first { shape in
      shape.id.rawValue == "c"
    })
    var bitmap = Bitmap(width: 10, height: 10)
    var everything = 0
    var near = 0
    var none = 0

    try bitmap.drawFlipped { context in
      let painter = ScenePainter(appearance: .light)
      everything = painter.paint(scene, in: context)
      near = painter.drawing(only: [box.frame.cgRect.insetBy(dx: 10, dy: 10)])
        .paint(scene, in: context)
      none = painter.drawing(only: [CGRect(x: -900, y: -900, width: 10, height: 10)])
        .paint(scene, in: context)
    }

    #expect(everything == 14)
    // Box `c`, and the line and the (empty) label of the arrow `b--c` ending on it.
    #expect(near == 3)
    #expect(none == 0)
  }
}
