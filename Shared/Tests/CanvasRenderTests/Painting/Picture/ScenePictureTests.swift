import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Foundation
import Testing

struct ScenePictureTests {
  private static let frame = Rect(x: 0, y: 0, width: 100, height: 50)

  private static func picture(
    _ shapes: [SceneShape],
    appearance: CanvasAppearance = .light,
    scale: Double = 1,
  ) throws -> Bitmap {
    let png = try #require(
      ScenePicture.png(of: SceneSample.scene(shapes), appearance: appearance, scale: scale),
    )
    return try Bitmap(png: png)
  }

  /// The pixel showing the scene point, at scale 1 with the 40-point margin.
  private static func pixel(
    in bitmap: Bitmap,
    atScene point: Point,
  ) -> Pixel {
    bitmap.pixel(x: Int(point.x) + 40, y: Int(point.y) + 40)
  }

  @Test(arguments: [1.0, 2.0])
  func `the picture is the bounds plus the margin, times the scale`(scale: Double) throws {
    let bitmap = try Self.picture([SceneSample.shape(frame: Self.frame)], scale: scale)

    #expect(bitmap.width == Int(180 * scale))
    #expect(bitmap.height == Int(130 * scale))
  }

  @Test(arguments: [(0.5, 90, 65), (0.65, 117, 85), (1.3, 234, 169)])
  func `at any scale, the picture is the size in points times the scale, rounded up`(
    scale: Double,
    width: Int,
    height: Int,
  ) throws {
    let scene = try SceneSample.scene([SceneSample.shape(frame: Self.frame)])
    let bitmap = try Self.picture([SceneSample.shape(frame: Self.frame)], scale: scale)

    let points = ScenePicture.pointSize(of: scene)
    #expect(points.width == 180)
    #expect(points.height == 130)
    #expect(ScenePicture.pixelCount(ofPoints: points.width, scale: scale) == width)
    #expect(ScenePicture.pixelCount(ofPoints: points.height, scale: scale) == height)
    #expect(bitmap.width == width)
    #expect(bitmap.height == height)
  }

  @Test(arguments: [CanvasAppearance.light, .dark])
  func `a point outside every shape is the canvas colour`(appearance: CanvasAppearance) throws {
    let bitmap = try Self.picture([SceneSample.shape(frame: Self.frame)], appearance: appearance)
    let canvas = Pixel(ScenePainter(appearance: appearance).canvasColor)

    #expect(bitmap.pixel(x: 5, y: 5).isClose(to: canvas))
    #expect(Self.pixel(in: bitmap, atScene: Point(x: 120, y: 70)).isClose(to: canvas))
  }

  @Test(arguments: [CanvasAppearance.light, .dark])
  func `a picture a fraction of a pixel over is the canvas colour to its last pixel`(
    appearance: CanvasAppearance,
  ) throws {
    let frame = Rect(x: 0, y: 0, width: 100.3, height: 50.4)
    let bitmap = try Self.picture([SceneSample.shape(frame: frame)], appearance: appearance)
    let canvas = Pixel(ScenePainter(appearance: appearance).canvasColor)
    let right = bitmap.width - 1
    let bottom = bitmap.height - 1

    #expect(bitmap.width == 181)
    #expect(bitmap.height == 131)
    for corner in [[0, 0], [right, 0], [0, bottom], [right, bottom], [90, bottom], [right, 65]] {
      let pixel = bitmap.pixel(x: corner[0], y: corner[1])
      #expect(pixel.isClose(to: canvas), "\(corner): \(pixel)")
    }
  }

  @Test(arguments: [ShapeForm.rectangle, .ellipse, .diamond, .frame])
  func `the middle of an opaque shape is its fill`(form: ShapeForm) throws {
    let bitmap = try Self.picture([SceneSample.shape(form: form, frame: Self.frame)])

    let middle = Self.pixel(in: bitmap, atScene: Point(x: 50, y: 25))
    #expect(middle.isClose(to: Pixel(red: 255, green: 0, blue: 0, alpha: 255)), "\(middle)")
  }

  @Test
  func `a translucent fill on its base differs from the canvas`() throws {
    var fill = SceneSample.blue
    fill.opacity = 0.12
    let bitmap = try Self.picture([SceneSample.shape(frame: Self.frame, fill: fill)])

    let middle = Self.pixel(in: bitmap, atScene: Point(x: 50, y: 25))
    #expect(!middle.isClose(to: Pixel(ScenePainter(appearance: .light).canvasColor)))
    #expect(!middle.isClose(to: Pixel(red: 0, green: 0, blue: 255, alpha: 255)))
    #expect(middle.alpha == 255)
  }

  @Test
  func `a text-only shape paints no fill or outline`() throws {
    let outline = DiagramStroke(color: SceneSample.blue, width: 6, pattern: .solid)
    let bitmap = try Self.picture([
      SceneSample.shape(form: .textOnly, frame: Self.frame, outline: outline),
    ])
    let canvas = Pixel(ScenePainter(appearance: .light).canvasColor)

    #expect(Self.pixel(in: bitmap, atScene: Point(x: 1, y: 1)).isClose(to: canvas))
    #expect(Self.pixel(in: bitmap, atScene: Point(x: 50, y: 25)).isClose(to: canvas))
  }

  @Test
  func `light and dark give different canvas pixels`() throws {
    let light = try Self.picture([])
    let dark = try Self.picture([], appearance: .dark)

    let lightCanvas = Pixel(ScenePainter(appearance: .light).canvasColor)
    let darkCanvas = Pixel(ScenePainter(appearance: .dark).canvasColor)
    #expect(light.pixel(x: 0, y: 0).isClose(to: lightCanvas))
    #expect(dark.pixel(x: 0, y: 0).isClose(to: darkCanvas))
    #expect(light.pixel(x: 0, y: 0) != dark.pixel(x: 0, y: 0))
  }

  @Test
  func `a picture never shows a selected shape's ring`() throws {
    let scene = try SceneSample.scene([SceneSample.shape(frame: Self.frame)])
    let selected = try scene.selecting([ItemIdentifier(validating: "a")])
    #expect(selected != scene)

    let plain = try Bitmap(png: #require(ScenePicture.png(of: scene, appearance: .light, scale: 1)))
    let picture = try Bitmap(
      png: #require(ScenePicture.png(of: selected, appearance: .light, scale: 1)),
    )

    #expect(picture.bytes == plain.bytes)
  }

  @Test
  func `a picture never shows a selected box's handles`() throws {
    let scene = try SceneSample.scene([SceneSample.shape(frame: Self.frame)])
    var handled = try scene.selecting([ItemIdentifier(validating: "a")])
    #expect(!handled.handles.isEmpty)
    handled.handles = [SceneHandle(edge: .bottomRight, point: Point(x: 100, y: 50))]

    let plain = try Bitmap(png: #require(ScenePicture.png(of: scene, appearance: .light, scale: 1)))
    let picture = try Bitmap(
      png: #require(ScenePicture.png(of: handled, appearance: .light, scale: 1)),
    )

    #expect(picture.bytes == plain.bytes)
  }

  @Test
  func `a picture never shows a selected note's ring`() throws {
    let plainNote = try SceneSample.note(frame: Self.frame)
    var selectedNote = plainNote
    selectedNote.isSelected = true
    let scene = DiagramScene(shapes: [], connectors: [], notes: [plainNote], bounds: Self.frame)
    let selected = DiagramScene(
      shapes: [],
      connectors: [],
      notes: [selectedNote],
      bounds: Self.frame,
    )
    #expect(selected != scene)

    let plain = try Bitmap(png: #require(ScenePicture.png(of: scene, appearance: .light, scale: 1)))
    let picture = try Bitmap(
      png: #require(ScenePicture.png(of: selected, appearance: .light, scale: 1)),
    )

    #expect(picture.bytes == plain.bytes)
  }

  @Test
  func `a picture never shows a selected arrow`() throws {
    let plainArrow = try SceneSample.connector(
      points: [
        Point(x: Self.frame.minX, y: Self.frame.center.y),
        Point(x: Self.frame.maxX, y: Self.frame.center.y),
      ],
      line: SceneSample.line(width: 4),
      label: SceneLabel(
        frame: Self.frame.insetBy(horizontal: 10, vertical: 10),
        cornerRadius: 4,
        texts: [],
      ),
    )
    var selectedArrow = plainArrow
    selectedArrow.isSelected = true
    let scene = DiagramScene(shapes: [], connectors: [plainArrow], notes: [], bounds: Self.frame)
    let selected = DiagramScene(
      shapes: [],
      connectors: [selectedArrow],
      notes: [],
      bounds: Self.frame,
    )
    #expect(selected != scene)

    let plain = try Bitmap(png: #require(ScenePicture.png(of: scene, appearance: .light, scale: 1)))
    let picture = try Bitmap(
      png: #require(ScenePicture.png(of: selected, appearance: .light, scale: 1)),
    )

    #expect(picture.bytes == plain.bytes)
  }

  @Test
  func `a picture never shows a selection box`() throws {
    let scene = try SceneSample.scene([SceneSample.shape(frame: Self.frame)])
    let boxed = scene.showing(selectionBox: Rect(x: -20, y: 10, width: 80, height: 30))
    #expect(boxed != scene)

    let plain = try Bitmap(png: #require(ScenePicture.png(of: scene, appearance: .light, scale: 1)))
    let picture = try Bitmap(
      png: #require(ScenePicture.png(of: boxed, appearance: .light, scale: 1)),
    )

    #expect(picture.bytes == plain.bytes)
  }

  @Test
  func `a picture never shows a drag's guides`() throws {
    let scene = try SceneSample.scene([SceneSample.shape(frame: Self.frame)])
    let guided = scene.showing(guides: [
      SceneGuide(start: Point(x: 50.5, y: -20), end: Point(x: 50.5, y: 70)),
    ])
    #expect(guided != scene)

    let plain = try Bitmap(png: #require(ScenePicture.png(of: scene, appearance: .light, scale: 1)))
    let picture = try Bitmap(
      png: #require(ScenePicture.png(of: guided, appearance: .light, scale: 1)),
    )

    #expect(picture.bytes == plain.bytes)
  }

  @Test(arguments: ScenePainterTextEditorTests.Edited.allCases)
  func `a picture of a scene with a text field shows the text`(
    edited: ScenePainterTextEditorTests.Edited,
  ) throws {
    let scene = try ScenePainterTextEditorTests.scene()
    let editing = try scene.showing(textEditor: ScenePainterTextEditorTests.editor(edited))
    #expect(editing != scene)

    let plain = try Bitmap(png: #require(ScenePicture.png(of: scene, appearance: .light, scale: 1)))
    let picture = try Bitmap(
      png: #require(ScenePicture.png(of: editing, appearance: .light, scale: 1)),
    )

    let isPlain = picture.bytes == plain.bytes
    #expect(isPlain)
  }

  @Test
  func `an empty scene gives a small blank picture`() throws {
    let bitmap = try Self.picture([])

    #expect(bitmap.width == 80)
    #expect(bitmap.height == 80)
  }

  @Test(arguments: [0.0, -1, .infinity, .nan])
  func `a scale that is not a positive number gives no picture`(scale: Double) {
    #expect(ScenePicture.png(of: SceneSample.scene([]), appearance: .light, scale: scale) == nil)
  }

  @Test
  func `a picture never shows a dot, an arrow being drawn or its target's ring`() throws {
    let scene = try SceneSample.scene([SceneSample.shape(frame: Self.frame)])
    var marked = scene
    marked.linkDot = try SceneLinkDot(
      shape: ItemIdentifier(validating: "a"),
      anchor: Point(x: 100, y: 25),
      side: .right,
    )
    marked = try marked.showing(link: SceneLink(
      start: Point(x: 118, y: 25),
      end: Point(x: 130, y: 45),
      target: ItemIdentifier(validating: "a"),
    ))
    #expect(marked != scene)

    let plain = try Bitmap(png: #require(ScenePicture.png(of: scene, appearance: .light, scale: 1)))
    let picture = try Bitmap(
      png: #require(ScenePicture.png(of: marked, appearance: .light, scale: 1)),
    )

    #expect(picture.bytes == plain.bytes)
  }
}
