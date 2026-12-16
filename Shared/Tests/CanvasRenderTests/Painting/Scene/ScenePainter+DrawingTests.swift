import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// An arrow drawing itself is painted cut to the part of its route its look says, by length from
/// its start, with its end head riding the tip of the cut, pointing along the route where the cut
/// is, and its start head from the first moment; its label and badge are as opaque as its look's
/// label opacity says. Drawn whole with its label in full, it is painted exactly as it is.
struct ScenePainterDrawingTests {
  private static func identifier(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  private static func painted(
    _ connector: SceneConnector,
    look: ItemLook?,
  ) throws -> Bitmap {
    let scene = DiagramScene(
      shapes: [],
      connectors: [connector],
      notes: [],
      bounds: Rect(x: 0, y: 0, width: 120, height: 60),
    )
    let item = try Self.identifier("c")
    let looks = look.map { [item: $0] } ?? [:]
    var bitmap = Bitmap(width: 120, height: 60)
    try bitmap.drawFlipped { context in
      ScenePainter(appearance: .light).paint(scene, in: context, looks: looks)
    }
    return bitmap
  }

  private static func drawn(
    _ part: Double,
    label: Double = 1,
  ) -> ItemLook {
    ItemLook(opacity: 1, scale: 1, drawn: part, labelOpacity: label)
  }

  /// A filled head 8 long and 8 wide whose tip is at the point, pointing right, or left.
  private static func head(
    at tip: Point,
    pointingLeft: Bool = false,
  ) -> SceneHead {
    let back = pointingLeft ? tip.x + 8 : tip.x - 8
    return SceneHead(
      head: .filled,
      tip: tip,
      leftCorner: Point(x: back, y: tip.y - 4),
      rightCorner: Point(x: back, y: tip.y + 4),
    )
  }

  /// An arrow 4 wide through the points, its end head pointing right at the last point.
  private static func arrow(
    _ points: [Point],
    hasStartHead: Bool = false,
    hasEndHead: Bool = true,
    label: SceneLabel? = nil,
    badge: SceneBadge? = nil,
  ) throws -> SceneConnector {
    try SceneConnector(
      id: identifier("c"),
      points: points,
      line: SceneSample.line(width: 4),
      startHead: hasStartHead ? points.first.map { tip in
        head(at: tip, pointingLeft: true)
      } : nil,
      endHead: hasEndHead ? points.last.map { tip in
        head(at: tip)
      } : nil,
      label: label,
      badge: badge,
    )
  }

  /// Down 40 from (10, 5), then right 100: 140 long.
  private static let bent = [Point(x: 10, y: 5), Point(x: 10, y: 45), Point(x: 110, y: 45)]

  @Test
  func `cut part way along a leg, the end head points along that leg`() throws {
    // 20 of 140 ends half way down the first leg, at (10, 25), so the head points down.
    let bitmap = try Self.painted(Self.arrow(Self.bent), look: Self.drawn(20 / 140))

    #expect(bitmap.pixel(x: 12, y: 18).alpha > 200)
    #expect(bitmap.pixel(x: 10, y: 27).alpha == 0)
    #expect(bitmap.pixel(x: 10, y: 45).alpha == 0)
    #expect(bitmap.paintedCount(in: CGRect(x: 100, y: 35, width: 20, height: 20)) == 0)
  }

  @Test
  func `cut exactly on a corner, the end head points along the leg that reaches it`() throws {
    // Down 40, then right 40: half of it ends on the corner, (10, 45).
    let route = [Point(x: 10, y: 5), Point(x: 10, y: 45), Point(x: 50, y: 45)]

    let bitmap = try Self.painted(Self.arrow(route), look: Self.drawn(0.5))

    #expect(bitmap.pixel(x: 12, y: 38).alpha > 200)
    #expect(bitmap.pixel(x: 15, y: 45).alpha == 0)
    #expect(bitmap.pixel(x: 30, y: 45).alpha == 0)
  }

  /// Which heads an arrow has.
  struct Ends: Sendable, CustomTestStringConvertible {
    let name: String
    let hasStartHead: Bool
    let hasEndHead: Bool

    var testDescription: String {
      name
    }
  }

  /// Arrows by their heads: none, at the end, at both ends.
  static let ends = [
    Ends(name: "none", hasStartHead: false, hasEndHead: false),
    Ends(name: "end", hasStartHead: false, hasEndHead: true),
    Ends(name: "both", hasStartHead: true, hasEndHead: true),
  ]

  @Test(arguments: ends)
  func `the start head shows from the first moment, the end head rides the tip`(
    ends: Ends,
  ) throws {
    let arrow = try Self.arrow(
      [Point(x: 5, y: 30), Point(x: 115, y: 30)],
      hasStartHead: ends.hasStartHead,
      hasEndHead: ends.hasEndHead,
    )

    let start = try Self.painted(arrow, look: Self.drawn(0.05))
    let half = try Self.painted(arrow, look: Self.drawn(0.5))
    let none = try Self.painted(arrow, look: Self.drawn(0))

    // The heads are 8 wide, the line 4: 6 back from a tip, a head reaches 3 from the line.
    #expect((start.pixel(x: 11, y: 32).alpha > 200) == ends.hasStartHead)
    #expect((half.pixel(x: 53, y: 32).alpha > 200) == ends.hasEndHead)
    #expect(half.pixel(x: 62, y: 30).alpha == 0)
    #expect(none.paintedCount(in: CGRect(x: 0, y: 0, width: 120, height: 60)) == 0)
  }

  @Test(arguments: ends)
  func `drawn whole with its label in full, an arrow is painted exactly as it is`(
    ends: Ends,
  ) throws {
    let arrow = try Self.arrow(
      Self.bent,
      hasStartHead: ends.hasStartHead,
      hasEndHead: ends.hasEndHead,
      label: SceneLabel(
        frame: Rect(x: 60, y: 20, width: 20, height: 20),
        cornerRadius: 0,
        texts: [],
      ),
      badge: SceneBadge(
        text: "",
        color: SceneSample.blue,
        frame: Rect(x: 20, y: 10, width: 20, height: 12),
      ),
    )

    let whole = try Self.painted(arrow, look: Self.drawn(1))
    let plain = try Self.painted(arrow, look: nil)

    #expect(whole.bytes == plain.bytes)
  }

  @Test(arguments: [(0, 0), (0.5, 128), (1, 255)] as [(Double, Int)])
  func `an arrow's label and badge are as opaque as its label opacity, its line in full`(
    label: Double,
    alpha: Int,
  ) throws {
    let arrow = try Self.arrow(
      [Point(x: 5, y: 30), Point(x: 115, y: 30)],
      label: SceneLabel(
        frame: Rect(x: 80, y: 10, width: 20, height: 40),
        cornerRadius: 0,
        texts: [],
      ),
      badge: SceneBadge(
        text: "",
        color: SceneSample.blue,
        frame: Rect(x: 20, y: 40, width: 20, height: 15),
      ),
    )

    let bitmap = try Self.painted(arrow, look: Self.drawn(1, label: label))

    #expect(abs(bitmap.pixel(x: 90, y: 14).alpha - alpha) <= 2, "\(bitmap.pixel(x: 90, y: 14))")
    #expect(abs(bitmap.pixel(x: 30, y: 47).alpha - alpha) <= 2, "\(bitmap.pixel(x: 30, y: 47))")
    #expect(bitmap.pixel(x: 40, y: 30).alpha == 255)
  }

  @Test(arguments: [0.25, 0.5, 0.99])
  func `a route of no length drawn part way paints as it does whole`(drawn: Double) throws {
    let arrow = try Self.arrow([Point(x: 60, y: 30), Point(x: 60, y: 30)])

    let part = try Self.painted(arrow, look: Self.drawn(drawn))
    let whole = try Self.painted(arrow, look: nil)

    #expect(part.bytes == whole.bytes)
    #expect(whole.paintedCount(in: CGRect(x: 0, y: 0, width: 120, height: 60)) > 0)
  }
}
