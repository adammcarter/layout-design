import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// A pulled-back arrow is painted cut to the part of its route its look says, by length from its
/// start, its end head riding back on the tip of the cut; and the items leaving a scene are painted
/// from it alone,
/// each at its look, with nothing else of that scene.
struct ScenePainterLeavingTests {
  private static func identifier(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  private static func painted(
    _ body: (ScenePainter, CGContext) throws -> Void,
  ) throws -> Bitmap {
    var bitmap = Bitmap(width: 120, height: 60)
    try bitmap.drawFlipped { context in
      try body(ScenePainter(appearance: .light), context)
    }
    return bitmap
  }

  /// A head pointing right whose tip is at the point.
  private static func head(at tip: Point) -> SceneHead {
    SceneHead(
      head: .filled,
      tip: tip,
      leftCorner: Point(x: tip.x - 8, y: tip.y - 4),
      rightCorner: Point(x: tip.x - 8, y: tip.y + 4),
    )
  }

  /// An arrow along the middle row, left to right, with a head at its end.
  private static func straight() throws -> SceneConnector {
    try SceneSample.connector(
      points: [Point(x: 5, y: 30), Point(x: 115, y: 30)],
      line: SceneSample.line(width: 4),
      endHead: head(at: Point(x: 115, y: 30)),
    )
  }

  private static func scene(_ connectors: [SceneConnector]) -> DiagramScene {
    DiagramScene(
      shapes: [],
      connectors: connectors,
      notes: [],
      bounds: Rect(x: 0, y: 0, width: 120, height: 60),
    )
  }

  @Test(arguments: [0.25, 0.5, 0.75])
  func `an arrow drawn part of the way is cut there by length, its end head on the tip`(
    drawn: Double,
  ) throws {
    let scene = try Self.scene([Self.straight()])
    let look = try [Self.identifier("c"): ItemLook(opacity: 1, scale: 1, drawn: drawn)]

    let bitmap = try Self.painted { painter, context in
      painter.paint(scene, in: context, looks: look)
    }

    let cut = 5 + 110 * drawn
    #expect(bitmap.pixel(x: Int(cut) - 3, y: 30).alpha == 255)
    #expect(bitmap.pixel(x: Int(cut) + 3, y: 30).alpha == 0)
    // The head is 8 wide, the line 4: 7 back from the tip, only the head reaches row 32.
    #expect(bitmap.pixel(x: Int(cut) - 7, y: 32).alpha > 200)
    #expect(bitmap.paintedCount(in: CGRect(x: 105, y: 24, width: 12, height: 12)) == 0)
  }

  @Test
  func `an arrow drawn whole is painted as it is with no look`() throws {
    let scene = try Self.scene([Self.straight()])

    let whole = try Self.painted { painter, context in
      try painter.paint(
        scene,
        in: context,
        looks: [Self.identifier("c"): ItemLook(opacity: 1, scale: 1, drawn: 1)],
      )
    }
    let plain = try Self.painted { painter, context in
      painter.paint(scene, in: context)
    }

    #expect(whole.bytes == plain.bytes)
    #expect(plain.paintedCount(in: CGRect(x: 105, y: 24, width: 12, height: 12)) > 0)
  }

  @Test
  func `an arrow drawn none of the way paints nothing of its line`() throws {
    let scene = try Self.scene([Self.straight()])

    let bitmap = try Self.painted { painter, context in
      try painter.paint(
        scene,
        in: context,
        looks: [Self.identifier("c"): ItemLook(opacity: 1, scale: 1, drawn: 0)],
      )
    }

    #expect(bitmap.paintedCount(in: CGRect(x: 0, y: 0, width: 120, height: 60)) == 0)
  }

  @Test
  func `an arrow round a corner is cut by the length along its route`() throws {
    // Down 40, then right 100: 140 long, so half of it ends 30 along the second leg.
    let bent = try SceneSample.connector(
      points: [Point(x: 10, y: 5), Point(x: 10, y: 45), Point(x: 110, y: 45)],
      line: SceneSample.line(width: 4),
    )
    let scene = Self.scene([bent])

    let bitmap = try Self.painted { painter, context in
      try painter.paint(
        scene,
        in: context,
        looks: [Self.identifier("c"): ItemLook(opacity: 1, scale: 1, drawn: 0.5)],
      )
    }

    #expect(bitmap.pixel(x: 10, y: 25).alpha == 255)
    #expect(bitmap.pixel(x: 35, y: 45).alpha == 255)
    #expect(bitmap.pixel(x: 46, y: 45).alpha == 0)
  }

  @Test
  func `a pulled-back arrow's label is as faded as its look`() throws {
    let labelled = try SceneSample.connector(
      points: [Point(x: 5, y: 30), Point(x: 115, y: 30)],
      line: SceneSample.line(width: 4),
      label: SceneLabel(
        frame: Rect(x: 80, y: 20, width: 20, height: 20),
        cornerRadius: 0,
        texts: [],
      ),
    )
    let scene = Self.scene([labelled])

    let bitmap = try Self.painted { painter, context in
      try painter.paint(
        scene,
        in: context,
        looks: [Self.identifier("c"): ItemLook(opacity: 0.5, scale: 1, drawn: 0.25)],
      )
    }

    let pill = bitmap.pixel(x: 90, y: 22)
    #expect(abs(pill.alpha - 128) <= 2, "\(pill)")
  }

  /// Boxes `a` and `b`, `b` selected, and the arrow.
  private static func boxes() throws -> DiagramScene {
    var right = try SceneSample.shape("b", frame: Rect(x: 60, y: 10, width: 40, height: 40))
    right.isSelected = true
    let left = try SceneSample.shape("a", frame: Rect(x: 10, y: 10, width: 30, height: 30))
    return try SceneSample.scene([left, right], connectors: [straight()])
  }

  @Test
  func `leaving items are painted alone at their looks, with no ring`() throws {
    let scene = try Self.boxes()
    var alone = try SceneSample.shape("b", frame: Rect(x: 60, y: 10, width: 40, height: 40))
    alone.isSelected = false
    let expected = SceneSample.scene([alone])

    let leaving = try Self.painted { painter, context in
      try painter.paintLeaving(
        scene,
        in: context,
        looks: [Self.identifier("b"): ItemLook(opacity: 1, scale: 1)],
      )
    }
    let plain = try Self.painted { painter, context in
      painter.paint(expected, in: context)
    }

    #expect(leaving.bytes == plain.bytes)
  }

  @Test
  func `with no item leaving, nothing of the scene is painted`() throws {
    let scene = try Self.boxes()

    let leaving = try Self.painted { painter, context in
      painter.paintLeaving(scene, in: context, looks: [:])
    }

    #expect(leaving.paintedCount(in: CGRect(x: 0, y: 0, width: 120, height: 60)) == 0)
  }

  @Test
  func `a leaving arrow is pulled back as its look says`() throws {
    let scene = try Self.boxes()
    let look = try [Self.identifier("c"): ItemLook(opacity: 1, scale: 1, drawn: 0.5)]

    let leaving = try Self.painted { painter, context in
      painter.paintLeaving(scene, in: context, looks: look)
    }
    let alone = try Self.painted { painter, context in
      try painter.paint(Self.scene([Self.straight()]), in: context, looks: look)
    }

    #expect(leaving.bytes == alone.bytes)
  }
}
