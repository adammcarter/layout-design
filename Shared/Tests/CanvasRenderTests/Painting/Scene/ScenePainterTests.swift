import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

struct ScenePainterTests {
  private static func painted(
    _ shapes: [SceneShape],
    width: Int = 100,
    height: Int = 60,
    appearance: CanvasAppearance = .light,
  ) throws -> Bitmap {
    var bitmap = Bitmap(width: width, height: height)
    try bitmap.drawFlipped { context in
      ScenePainter(appearance: appearance).paint(SceneSample.scene(shapes), in: context)
    }
    return bitmap
  }

  private static func shape(
    texts: [SceneText] = [],
    badge: SceneBadge? = nil,
  ) throws -> SceneShape {
    var shape = try SceneSample.shape(
      frame: Rect(x: 10, y: 10, width: 80, height: 40),
      fill: SceneSample.clear,
      hasBase: false,
    )
    shape.texts = texts
    shape.badge = badge
    return shape
  }

  private static func bare(
    _ form: ShapeForm,
    on appearance: CanvasAppearance,
  ) throws -> Bitmap {
    try painted(
      [
        SceneSample.shape(
          form: form,
          frame: Rect(x: 10, y: 10, width: 80, height: 40),
          fill: nil,
          outline: DiagramStroke(color: nil, width: 2, pattern: .solid),
          hasBase: false,
        ),
      ],
      appearance: appearance,
    )
  }

  private static func gray(_ opacity: Double) -> DiagramColor {
    DiagramColor(red: 142.0 / 255, green: 142.0 / 255, blue: 147.0 / 255, opacity: opacity)
  }

  private static func brightestRed(
    in bitmap: Bitmap,
    columns: Range<Int>,
    rows: Range<Int>,
  ) -> Int {
    var brightest = 0
    for column in columns {
      for row in rows {
        brightest = max(brightest, bitmap.pixel(x: column, y: row).red)
      }
    }
    return brightest
  }

  @Test(
    arguments: [
      (CanvasAppearance.light, [0.965, 0.965, 0.972]),
      (.dark, [0.115, 0.115, 0.125]),
    ],
  )
  func `the canvas colour follows the appearance`(
    appearance: CanvasAppearance,
    expected: [Double],
  ) {
    let components = ScenePainter(appearance: appearance).canvasColor.components ?? []

    #expect(components.map(Double.init) == expected + [1])
  }

  @Test
  func `a frame that saves no colours is dark on a light canvas and light on a dark one`() throws {
    let light = try Self.bare(.frame, on: .light)
    let dark = try Self.bare(.frame, on: .dark)

    #expect(light.pixel(x: 50, y: 30).alpha > 0)
    #expect(light.pixel(x: 50, y: 30).red == 0)
    #expect(light.pixel(x: 11, y: 30).alpha > light.pixel(x: 50, y: 30).alpha)
    #expect(light.pixel(x: 11, y: 30).red == 0)
    #expect(dark.pixel(x: 50, y: 30).red > 0)
    #expect(dark.pixel(x: 11, y: 30).alpha > dark.pixel(x: 50, y: 30).alpha)
    #expect(dark.pixel(x: 11, y: 30).red > 0)
  }

  @Test(arguments: [CanvasAppearance.light, .dark])
  func `a plain shape that saves no colours is drawn as a grey box is`(
    appearance: CanvasAppearance,
  ) throws {
    let saved = try Self.painted(
      [
        SceneSample.shape(
          frame: Rect(x: 10, y: 10, width: 80, height: 40),
          fill: Self.gray(0.12),
          outline: DiagramStroke(color: Self.gray(0.22), width: 2, pattern: .solid),
          hasBase: false,
        ),
      ],
      appearance: appearance,
    )

    let bare = try Self.bare(.rectangle, on: appearance)

    #expect(bare.pixel(x: 50, y: 30).alpha > 0)
    #expect(bare.pixel(x: 11, y: 30).alpha > bare.pixel(x: 50, y: 30).alpha)
    #expect(bare.bytes == saved.bytes)
  }

  @Test
  func `a saved colour is drawn the same on a light and a dark canvas`() throws {
    let shape = try SceneSample.shape(
      frame: Rect(x: 10, y: 10, width: 80, height: 40),
      fill: SceneSample.blue,
      outline: DiagramStroke(color: SceneSample.red, width: 2, pattern: .solid),
      hasBase: false,
    )

    let light = try Self.painted([shape], appearance: .light)
    let dark = try Self.painted([shape], appearance: .dark)

    #expect(light.pixel(x: 50, y: 30) == Pixel(red: 0, green: 0, blue: 255, alpha: 255))
    #expect(light.bytes == dark.bytes)
  }

  @Test
  func `an icon with no colour to take is dark on a light canvas and light on a dark one`() throws {
    var shape = try Self.shape()
    shape.icon = SceneIcon(
      icon: .hexagon,
      color: nil,
      frame: Rect(x: 20, y: 15, width: 30, height: 30),
    )

    let light = try Self.painted([shape], appearance: .light)
    let dark = try Self.painted([shape], appearance: .dark)

    #expect(light.paintedCount(in: CGRect(x: 20, y: 15, width: 30, height: 30)) > 0)
    #expect(Self.brightestRed(in: light, columns: 20 ..< 50, rows: 15 ..< 45) == 0)
    #expect(Self.brightestRed(in: dark, columns: 20 ..< 50, rows: 15 ..< 45) > 0)
  }

  @Test
  func `the painter leaves everything outside the shapes untouched`() throws {
    let bitmap = try Self.painted([SceneSample.shape(frame: Rect(
      x: 20,
      y: 20,
      width: 20,
      height: 20,
    ))])

    #expect(bitmap.pixel(x: 5, y: 5).alpha == 0)
    #expect(bitmap.pixel(x: 30, y: 30) == Pixel(red: 255, green: 0, blue: 0, alpha: 255))
  }

  @Test
  func `the outline is drawn inside the frame`() throws {
    let outline = DiagramStroke(color: SceneSample.blue, width: 4, pattern: .solid)
    let shape = try SceneSample.shape(
      frame: Rect(x: 10, y: 10, width: 40, height: 40),
      fill: SceneSample.clear,
      outline: outline,
      hasBase: false,
    )

    let bitmap = try Self.painted([shape])

    #expect(bitmap.pixel(x: 11, y: 30) == Pixel(red: 0, green: 0, blue: 255, alpha: 255))
    #expect(bitmap.pixel(x: 9, y: 30).alpha == 0)
    #expect(bitmap.pixel(x: 30, y: 30).alpha == 0)
  }

  @Test
  func `a text is drawn inside its frame`() throws {
    let frame = Rect(x: 20, y: 20, width: 60, height: 16)
    let text = SceneText(
      text: "Orders",
      role: .title,
      frame: frame,
      isCentered: false,
      isStruckThrough: false,
    )

    let bitmap = try Self.painted([Self.shape(texts: [text])])

    #expect(bitmap.paintedCount(in: CGRect(x: 20, y: 20, width: 60, height: 16)) > 0)
  }

  @Test
  func `a text too wide for its frame is cut at the frame`() throws {
    let frame = Rect(x: 20, y: 20, width: 40, height: 16)
    let text = SceneText(
      text: "A title far too long for this frame",
      role: .title,
      frame: frame,
      isCentered: false,
      isStruckThrough: false,
    )

    let bitmap = try Self.painted([Self.shape(texts: [text])])

    #expect(bitmap.paintedCount(in: CGRect(x: 20, y: 20, width: 40, height: 16)) > 0)
    #expect(bitmap.paintedCount(in: CGRect(x: 62, y: 18, width: 38, height: 20)) == 0)
  }

  @Test
  func `a struck-through text paints more than the same text plain`() throws {
    let frame = Rect(x: 20, y: 20, width: 60, height: 16)
    let plain = SceneText(
      text: "Orders",
      role: .title,
      frame: frame,
      isCentered: true,
      isStruckThrough: false,
    )
    var struck = plain
    struck.isStruckThrough = true

    let plainCount = try Self.painted([Self.shape(texts: [plain])]).paintedCount(in: frame.cgRect)
    let struckCount = try Self.painted([Self.shape(texts: [struck])]).paintedCount(in: frame.cgRect)

    #expect(struckCount > plainCount)
  }

  @Test
  func `a badge is a capsule in its colour`() throws {
    let badge = SceneBadge(
      text: "NEW",
      color: SceneSample.blue,
      frame: Rect(x: 50, y: 2, width: 33, height: 15),
    )

    let bitmap = try Self.painted([Self.shape(badge: badge)])

    #expect(bitmap.pixel(x: 54, y: 9) == Pixel(red: 0, green: 0, blue: 255, alpha: 255))
    #expect(bitmap.pixel(x: 50, y: 2).alpha < 255)
  }

  @Test(arguments: [DiagramIcon.person, .window, .hexagon, .cylinder, .tray, .cloud, .puzzle])
  func `every icon is drawn in its frame`(icon: DiagramIcon) throws {
    var shape = try Self.shape()
    shape.icon = SceneIcon(
      icon: icon,
      color: SceneSample.blue,
      frame: Rect(x: 20, y: 20, width: 22, height: 22),
    )

    let bitmap = try Self.painted([shape])

    #expect(bitmap.paintedCount(in: CGRect(x: 20, y: 20, width: 22, height: 22)) > 0)
    #expect(bitmap.paintedCount(in: CGRect(x: 50, y: 20, width: 40, height: 30)) == 0)
  }

  @Test(arguments: [CanvasAppearance.light, .dark])
  func `a frame's title has no outline round it: it is the canvas colour to its edge`(
    appearance: CanvasAppearance,
  ) throws {
    let canvas = Pixel(ScenePainter(appearance: appearance).canvasColor)
    let title = SceneText(
      text: "",
      role: .frameTitle,
      frame: Rect(x: 30, y: 25, width: 40, height: 10),
      isCentered: false,
      isStruckThrough: false,
    )

    let bitmap = try Self.painted([Self.shape(texts: [title])], appearance: appearance)

    for column in [34, 50, 66] {
      #expect(bitmap.pixel(x: column, y: 22).isClose(to: canvas))
      #expect(bitmap.pixel(x: column, y: 37).isClose(to: canvas))
    }
  }
}
