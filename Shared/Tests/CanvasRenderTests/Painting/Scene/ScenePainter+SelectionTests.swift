import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

struct ScenePainterSelectionTests {
  private static let accent = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)

  /// Where a run of painted pixels starts and how long it is, from the first pixel looked at.
  private struct Run: Equatable {
    let start: Int
    let length: Int
  }

  /// The first run of painted pixels along the pixels, counted from the first.
  private static func firstRun(in pixels: [Pixel]) -> Run? {
    let painted = pixels.map { pixel in
      pixel.alpha > 127
    }
    guard let start = painted.firstIndex(of: true) else {
      return nil
    }

    let length = painted[start...].prefix { isPainted in
      isPainted
    }.count
    return Run(start: start, length: length)
  }

  /// A rectangle drawn with nothing of its own, 100 by 50 points on screen at the zoom, its
  /// top-left corner 50 points in from the top-left of a 200 by 150 bitmap, selected.
  private static func paintedSelection(
    zoom: Double,
    accent: CGColor?,
  ) throws -> Bitmap {
    var shape = try SceneSample.shape(
      frame: Rect(x: 0, y: 0, width: 100 / zoom, height: 50 / zoom),
      fill: SceneSample.clear,
      hasBase: false,
    )
    shape.isSelected = true
    var bitmap = Bitmap(width: 200, height: 150)
    try bitmap.drawFlipped { context in
      context.translateBy(x: 50, y: 50)
      context.scaleBy(x: zoom, y: zoom)
      ScenePainter(appearance: .light, accent: accent, zoom: zoom)
        .paint(SceneSample.scene([shape]), in: context)
    }
    return bitmap
  }

  /// A scene with something of everything a ring could be drawn over.
  private static func busyScene() throws -> DiagramScene {
    let ellipse = try SceneSample.shape(
      form: .ellipse,
      frame: Rect(x: 120, y: 10, width: 60, height: 40),
      outline: SceneSample.line(width: 2),
    )
    let connector = try SceneSample.connector(
      points: [Point(x: 60, y: 30), Point(x: 120, y: 30)],
      line: SceneSample.line(width: 1.5, pattern: .dashed),
    )
    return try SceneSample.scene(
      [
        SceneSample.shape(form: .frame, frame: Rect(x: 0, y: 0, width: 200, height: 100)),
        SceneSample.shape(frame: Rect(x: 10, y: 10, width: 50, height: 40), fill: SceneSample.blue),
        ellipse,
      ],
      connectors: [connector],
      notes: [SceneSample.note(frame: Rect(x: 60, y: 60, width: 80, height: 30))],
    )
  }

  private static func painted(
    _ scene: DiagramScene,
    with painter: ScenePainter,
  ) throws -> Bitmap {
    var bitmap = Bitmap(width: 300, height: 200)
    try bitmap.drawFlipped { context in
      context.translateBy(x: 50, y: 50)
      painter.paint(scene, in: context)
    }
    return bitmap
  }

  @Test(arguments: [0.1, 1, 4], [true, false])
  func `the ring is 2 points thick and 3 points clear of the shape on screen at any zoom`(
    zoom: Double,
    hasAccent: Bool,
  ) throws {
    let bitmap = try Self.paintedSelection(zoom: zoom, accent: hasAccent ? Self.accent : nil)

    // Out from the right edge, at x 150, along the middle row; and up from the top edge, at
    // y 50, along the middle column.
    let rightwards = (150 ..< 200).map { x in
      bitmap.pixel(x: x, y: 75)
    }
    let upwards = (0 ..< 50).reversed().map { y in
      bitmap.pixel(x: 100, y: y)
    }
    let expected = Run(start: 3, length: 2)
    #expect(Self.firstRun(in: rightwards) == expected)
    #expect(Self.firstRun(in: upwards) == expected)
    if hasAccent {
      let ring = bitmap.pixel(x: 153, y: 75)
      #expect(ring.isClose(to: Pixel(Self.accent)), "\(ring)")
    }
  }

  /// A selected shape of the form, 100 by 50, its top-left corner 50 in from the top-left of
  /// a 200 by 150 bitmap, painted at actual size.
  private static func paintedSelection(of form: ShapeForm) throws -> Bitmap {
    var shape = try SceneSample.shape(
      form: form,
      frame: Rect(x: 0, y: 0, width: 100, height: 50),
      fill: SceneSample.clear,
      hasBase: false,
    )
    shape.isSelected = true
    var bitmap = Bitmap(width: 200, height: 150)
    try bitmap.drawFlipped { context in
      context.translateBy(x: 50, y: 50)
      ScenePainter(appearance: .light, accent: Self.accent)
        .paint(SceneSample.scene([shape]), in: context)
    }
    return bitmap
  }

  /// Whether the pixel under the point, in the bitmap's points, is painted.
  private static func isPainted(
    _ bitmap: Bitmap,
    at point: CGPoint,
  ) -> Bool {
    bitmap.pixel(x: Int(point.x.rounded(.down)), y: Int(point.y.rounded(.down))).alpha > 127
  }

  @Test(arguments: [ShapeForm.ellipse, .diamond])
  func `the ring round an ellipse or a diamond leaves the corners of its frame alone`(
    form: ShapeForm,
  ) throws {
    let bitmap = try Self.paintedSelection(of: form)

    // Just outside the frame's top-right corner, where a rectangle's ring would run.
    #expect(bitmap.paintedCount(in: CGRect(x: 148, y: 44, width: 8, height: 8)) == 0)
  }

  @Test
  func `the ring round an ellipse is 2 points thick and 3 points clear at its sides`() throws {
    let bitmap = try Self.paintedSelection(of: .ellipse)

    let rightwards = (150 ..< 200).map { x in
      bitmap.pixel(x: x, y: 75)
    }
    let upwards = (0 ..< 50).reversed().map { y in
      bitmap.pixel(x: 100, y: y)
    }
    #expect(Self.firstRun(in: rightwards) == Run(start: 3, length: 2))
    #expect(Self.firstRun(in: upwards) == Run(start: 3, length: 2))
  }

  @Test
  func `the ring round a diamond runs 3 points clear of its slanted sides`() throws {
    let bitmap = try Self.paintedSelection(of: .diamond)

    // Out from the middle of the top-right side, square to it: the side runs from (100, 50)
    // to (150, 75), so straight out is (25, -50) over its length.
    let length = (25.0 * 25 + 50 * 50).squareRoot()
    let middle = CGPoint(x: 125, y: 62.5)
    let out = { (distance: Double) in
      CGPoint(x: middle.x + 25 / length * distance, y: middle.y - 50 / length * distance)
    }
    #expect(!Self.isPainted(bitmap, at: out(1.5)))
    #expect(Self.isPainted(bitmap, at: out(4)))
    #expect(!Self.isPainted(bitmap, at: out(6.5)))
  }

  @Test
  func `a scene with nothing selected paints the same pixels whatever the accent and the zoom`(
  ) throws {
    let scene = try Self.busyScene()

    let plain = try Self.painted(scene, with: ScenePainter(appearance: .light))
    let tuned = try Self.painted(
      scene,
      with: ScenePainter(appearance: .light, accent: Self.accent, zoom: 0.25),
    )

    #expect(plain.bytes == tuned.bytes)
    #expect(plain.paintedCount(in: CGRect(x: 0, y: 0, width: 300, height: 200)) > 0)
  }

  @Test
  func `selecting a shape paints a ring round it and changes nothing else`() throws {
    let scene = try Self.busyScene()
    let painter = ScenePainter(appearance: .light, accent: Self.accent)

    let plain = try Self.painted(scene, with: painter)
    let selected = try Self.painted(
      scene.selecting([ItemIdentifier(validating: "a")]),
      with: painter,
    )

    #expect(plain.bytes != selected.bytes)
  }

  /// A selected note's card, 100 by 50 points on screen at the zoom, its top-left corner 50
  /// points in from the top-left of a 200 by 150 bitmap.
  private static func paintedNoteSelection(zoom: Double) throws -> Bitmap {
    var note = try SceneSample.note(frame: Rect(x: 0, y: 0, width: 100 / zoom, height: 50 / zoom))
    note.isSelected = true
    var bitmap = Bitmap(width: 200, height: 150)
    try bitmap.drawFlipped { context in
      context.translateBy(x: 50, y: 50)
      context.scaleBy(x: zoom, y: zoom)
      ScenePainter(appearance: .light, accent: Self.accent, zoom: zoom)
        .paint(SceneSample.scene([], notes: [note]), in: context)
    }
    return bitmap
  }

  @Test(arguments: [0.1, 4])
  func `the ring round a note's card is as thick and as clear on screen as a box's`(
    zoom: Double,
  ) throws {
    let note = try Self.paintedNoteSelection(zoom: zoom)
    let box = try Self.paintedSelection(zoom: zoom, accent: Self.accent)

    let rightwards = { (bitmap: Bitmap) in
      Self.firstRun(in: (150 ..< 200).map { x in bitmap.pixel(x: x, y: 75) })
    }
    let upwards = { (bitmap: Bitmap) in
      Self.firstRun(in: (0 ..< 50).reversed().map { y in bitmap.pixel(x: 100, y: y) })
    }
    #expect(rightwards(note) == Run(start: 3, length: 2))
    #expect(upwards(note) == Run(start: 3, length: 2))
    #expect(rightwards(note) == rightwards(box))
    #expect(upwards(note) == upwards(box))
    let ring = note.pixel(x: 153, y: 75)
    #expect(ring.isClose(to: Pixel(Self.accent)), "\(ring)")
  }
}
