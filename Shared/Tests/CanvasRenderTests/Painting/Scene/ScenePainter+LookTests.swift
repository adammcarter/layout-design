import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// Painting some items of a scene at a look of their own: how opaque, and how large about
/// their own centre. None is today's painting.
struct ScenePainterLookTests {
  private static func painted(
    _ scene: DiagramScene,
    looks: [ItemIdentifier: ItemLook]? = nil,
  ) throws -> Bitmap {
    var bitmap = Bitmap(width: 120, height: 60)
    try bitmap.drawFlipped { context in
      let painter = ScenePainter(appearance: .light)
      if let looks {
        painter.paint(scene, in: context, looks: looks)
      } else {
        painter.paint(scene, in: context)
      }
    }
    return bitmap
  }

  private static func box(
    _ id: String,
    frame: Rect,
  ) throws -> SceneShape {
    try SceneSample.shape(id, frame: frame, fill: SceneSample.blue, hasBase: false)
  }

  private static let left = Rect(x: 10, y: 10, width: 30, height: 30)
  private static let right = Rect(x: 60, y: 10, width: 40, height: 40)

  /// Two boxes, an arrow along the bottom and a note.
  private static func scene(
    shapes: [String] = ["a", "b"],
    hasArrow: Bool = true,
    hasNote: Bool = true,
  ) throws -> DiagramScene {
    let frames = ["a": left, "b": right]
    let boxes = try shapes.map { name in
      try box(name, frame: frames[name] ?? left)
    }
    let arrow = try SceneSample.connector(
      "c",
      points: [Point(x: 5, y: 55), Point(x: 115, y: 55)],
      line: SceneSample.line(width: 4),
    )
    let note = try SceneSample.note(frame: Rect(x: 104, y: 4, width: 12, height: 12))
    return SceneSample.scene(
      boxes,
      connectors: hasArrow ? [arrow] : [],
      notes: hasNote ? [note] : [],
    )
  }

  private static func identifier(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  @Test(arguments: [
    [:],
    ["b": ItemLook(opacity: 1, scale: 1)],
    ["b": ItemLook(opacity: 1, scale: 1), "c": ItemLook(opacity: 1, scale: 1)],
  ] as [[String: ItemLook]])
  func `no look, or a look fully opaque at its own size, paints exactly as today`(
    looks: [String: ItemLook],
  ) throws {
    let scene = try Self.scene()
    var keyed: [ItemIdentifier: ItemLook] = [:]
    for (name, look) in looks {
      try keyed[Self.identifier(name)] = look
    }

    let today = try Self.painted(scene)
    let looked = try Self.painted(scene, looks: keyed)

    #expect(looked.bytes == today.bytes)
  }

  @Test(arguments: ["b", "c", "n"])
  func `an item at no opacity is not painted at all, and the rest is as today`(
    name: String,
  ) throws {
    let scene = try Self.scene()
    let without = try Self.scene(
      shapes: name == "b" ? ["a"] : ["a", "b"],
      hasArrow: name != "c",
      hasNote: name != "n",
    )

    let looked = try Self.painted(
      scene,
      looks: [Self.identifier(name): ItemLook(opacity: 0, scale: 0.92)],
    )

    #expect(try looked.bytes == Self.painted(without).bytes)
  }

  @Test
  func `part of the way, a box is fainter and smaller about its own centre`() throws {
    let scene = try Self.scene(hasArrow: false, hasNote: false)
    let today = try Self.painted(scene)

    let looked = try Self.painted(
      scene,
      looks: [Self.identifier("b"): ItemLook(opacity: 0.5, scale: 0.5)],
    )

    // The box is 60 to 100 across and 10 to 50 down; at half size, 70 to 90 and 20 to 40.
    let middle = looked.pixel(x: 80, y: 30)
    #expect(abs(middle.alpha - 128) <= 2, "\(middle)")
    #expect(today.pixel(x: 80, y: 30).alpha == 255)
    #expect(looked.pixel(x: 63, y: 13).alpha == 0)
    #expect(looked.pixel(x: 97, y: 47).alpha == 0)
    #expect(looked.pixel(x: 72, y: 22).alpha > 0)
    #expect(looked.pixel(x: 25, y: 25) == today.pixel(x: 25, y: 25))
  }

  @Test
  func `part of the way, an arrow is fainter where it lies`() throws {
    let scene = try Self.scene(shapes: [], hasNote: false)
    let today = try Self.painted(scene)

    let looked = try Self.painted(
      scene,
      looks: [Self.identifier("c"): ItemLook(opacity: 0.5, scale: 1)],
    )

    let point = looked.pixel(x: 50, y: 55)
    #expect(today.pixel(x: 50, y: 55).alpha == 255)
    #expect(abs(point.alpha - 128) <= 2, "\(point)")
  }
}
