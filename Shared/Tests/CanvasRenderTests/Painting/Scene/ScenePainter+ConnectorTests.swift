import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

struct ScenePainterConnectorTests {
  private static let red = Pixel(red: 255, green: 0, blue: 0, alpha: 255)
  private static let blue = Pixel(red: 0, green: 0, blue: 255, alpha: 255)
  private static let canvas = Pixel(ScenePainter(appearance: .light).canvasColor)

  private static func painted(
    _ connectors: [SceneConnector],
    over shapes: [SceneShape] = [],
    appearance: CanvasAppearance = .light,
  ) throws -> Bitmap {
    var bitmap = Bitmap(width: 100, height: 60)
    try bitmap.drawFlipped { context in
      ScenePainter(appearance: appearance)
        .paint(SceneSample.scene(shapes, connectors: connectors), in: context)
    }
    return bitmap
  }

  private static func head(_ head: ConnectorHead) -> SceneHead {
    SceneHead(
      head: head,
      tip: Point(x: 90, y: 30),
      leftCorner: Point(x: 60, y: 15),
      rightCorner: Point(x: 60, y: 45),
    )
  }

  @Test
  func `a line that saves no colour is dark on a light canvas and light on a dark one`() throws {
    let connector = try SceneSample.connector(
      points: [Point(x: 10, y: 30), Point(x: 90, y: 30)],
      line: DiagramStroke(color: nil, width: 4, pattern: .solid),
      endHead: Self.head(.filled),
    )

    let light = try Self.painted([connector], appearance: .light)
    let dark = try Self.painted([connector], appearance: .dark)

    for column in 20 ..< 50 {
      #expect(light.pixel(x: column, y: 30).red == 0)
      #expect(abs(light.pixel(x: column, y: 30).alpha - 94) <= 2)
      #expect(dark.pixel(x: column, y: 30).red > 0)
      #expect(abs(dark.pixel(x: column, y: 30).alpha - 105) <= 2)
    }
    #expect(light.pixel(x: 75, y: 30).alpha > 0)
    #expect(light.pixel(x: 75, y: 30).red == 0)
    #expect(dark.pixel(x: 75, y: 30).red > 0)
  }

  @Test
  func `a line that saves a colour is drawn in it on a dark canvas too`() throws {
    let bitmap = try Self.painted(
      [
        SceneSample.connector(
          points: [Point(x: 10, y: 30), Point(x: 90, y: 30)],
          line: SceneSample.line(width: 4),
        ),
      ],
      appearance: .dark,
    )

    #expect(bitmap.pixel(x: 30, y: 30) == Self.red)
  }

  @Test
  func `a line is painted through its corners in its colour, and nowhere else`() throws {
    let bitmap = try Self.painted([
      SceneSample.connector(
        points: [Point(x: 10, y: 10), Point(x: 50, y: 10), Point(x: 50, y: 50)],
        line: SceneSample.line(width: 4),
      ),
    ])

    #expect(bitmap.pixel(x: 30, y: 10) == Self.red)
    #expect(bitmap.pixel(x: 50, y: 30) == Self.red)
    #expect(bitmap.pixel(x: 30, y: 30).alpha == 0)
    #expect(bitmap.pixel(x: 70, y: 10).alpha == 0)
  }

  @Test(
    arguments: [
      (LinePattern.solid, false),
      (.dashed, true),
      (.dotted, true),
    ],
  )
  func `a dashed or dotted line has gaps and a solid line has none`(
    pattern: LinePattern,
    hasGaps: Bool,
  ) throws {
    let bitmap = try Self.painted([
      SceneSample.connector(
        points: [Point(x: 10, y: 30), Point(x: 90, y: 30)],
        line: SceneSample.line(width: 2, pattern: pattern),
      ),
    ])

    let alphas = (20 ..< 80).map { column in
      bitmap.pixel(x: column, y: 30).alpha
    }

    #expect(alphas.contains(255))
    #expect(alphas.contains(0) == hasGaps)
  }

  @Test(
    arguments: [
      (ConnectorHead.filled, true),
      (.open, false),
    ],
  )
  func `a filled head is painted solid and an open head only along its two edges`(
    kind: ConnectorHead,
    isInsidePainted: Bool,
  ) throws {
    let bitmap = try Self.painted([
      SceneSample.connector(
        points: [Point(x: 10, y: 30), Point(x: 90, y: 30)],
        line: SceneSample.line(width: 2),
        endHead: Self.head(kind),
      ),
    ])

    #expect((bitmap.pixel(x: 75, y: 27) == Self.red) == isInsidePainted)
    #expect(bitmap.pixel(x: 75, y: 23).alpha > 0)
    #expect(bitmap.pixel(x: 75, y: 15).alpha == 0)
    #expect(bitmap.pixel(x: 30, y: 30) == Self.red)
  }

  @Test
  func `a line is painted over a frame and under every other shape`() throws {
    let frame = try SceneSample.shape(
      form: .frame,
      frame: Rect(x: 0, y: 0, width: 100, height: 60),
      fill: SceneSample.blue,
      hasBase: false,
    )
    let box = try SceneSample.shape(
      frame: Rect(x: 40, y: 20, width: 20, height: 20),
      fill: SceneSample.blue,
    )

    let bitmap = try Self.painted(
      [
        SceneSample.connector(
          points: [Point(x: 10, y: 30), Point(x: 90, y: 30)],
          line: SceneSample.line(width: 4),
        ),
      ],
      over: [frame, box],
    )

    #expect(bitmap.pixel(x: 20, y: 30) == Self.red)
    #expect(bitmap.pixel(x: 50, y: 30) == Self.blue)
    #expect(bitmap.pixel(x: 20, y: 10) == Self.blue)
  }

  @Test
  func `a label's pill is painted in the canvas colour over the line and over shapes`() throws {
    let box = try SceneSample.shape(frame: Rect(x: 0, y: 0, width: 100, height: 60))
    let label = SceneLabel(
      frame: Rect(x: 30, y: 20, width: 40, height: 20),
      cornerRadius: 10,
      texts: [],
    )

    let bitmap = try Self.painted(
      [
        SceneSample.connector(
          points: [Point(x: 10, y: 30), Point(x: 90, y: 30)],
          line: DiagramStroke(color: SceneSample.blue, width: 4, pattern: .solid),
          label: label,
        ),
      ],
      over: [box],
    )

    #expect(bitmap.pixel(x: 50, y: 30).isClose(to: Self.canvas))
    #expect(bitmap.pixel(x: 50, y: 24).isClose(to: Self.canvas))
    #expect(!bitmap.pixel(x: 30, y: 30).isClose(to: Self.canvas))
    #expect(bitmap.pixel(x: 50, y: 10) == Self.red)
  }

  @Test(arguments: [CanvasAppearance.light, .dark])
  func `a label's pill has no outline: it is the canvas colour to its edge`(
    appearance: CanvasAppearance,
  ) throws {
    let canvas = Pixel(ScenePainter(appearance: appearance).canvasColor)
    let label = SceneLabel(
      frame: Rect(x: 30, y: 20, width: 40, height: 20),
      cornerRadius: 10,
      texts: [],
    )

    let bitmap = try Self.painted(
      [
        SceneSample.connector(
          points: [Point(x: 10, y: 30), Point(x: 90, y: 30)],
          line: SceneSample.line(width: 0),
          label: label,
        ),
      ],
      appearance: appearance,
    )

    for column in [42, 50, 58] {
      #expect(bitmap.pixel(x: column, y: 20).isClose(to: canvas, allowance: 10))
      #expect(bitmap.pixel(x: column, y: 39).isClose(to: canvas, allowance: 10))
    }
  }

  @Test
  func `a label's text is painted inside its pill`() throws {
    let label = SceneLabel(
      frame: Rect(x: 20, y: 20, width: 60, height: 20),
      cornerRadius: 10,
      texts: [
        SceneText(
          text: "calls",
          role: .connectorLabel,
          frame: Rect(x: 27, y: 22, width: 46, height: 16),
          isCentered: true,
          isStruckThrough: false,
        ),
      ],
    )

    let bitmap = try Self.painted([
      SceneSample.connector(
        points: [Point(x: 10, y: 30), Point(x: 90, y: 30)],
        line: SceneSample.line(width: 0),
        label: label,
      ),
    ])

    let inked = (35 ..< 65).flatMap { column in
      (24 ..< 36).map { row in
        bitmap.pixel(x: column, y: row)
      }
    }.filter { pixel in
      !pixel.isClose(to: Self.canvas, allowance: 40)
    }

    #expect(inked.count > 20)
    #expect(bitmap.pixel(x: 24, y: 30).isClose(to: Self.canvas))
  }

  @Test
  func `a connector's badge is painted in the badge's colour`() throws {
    let badge = SceneBadge(
      text: "",
      color: SceneSample.blue,
      frame: Rect(x: 40, y: 22, width: 30, height: 16),
    )

    let bitmap = try Self.painted([
      SceneSample.connector(
        points: [Point(x: 10, y: 30), Point(x: 90, y: 30)],
        line: SceneSample.line(width: 4),
        badge: badge,
      ),
    ])

    #expect(bitmap.pixel(x: 55, y: 30) == Self.blue)
    #expect(bitmap.pixel(x: 20, y: 30) == Self.red)
  }
}
