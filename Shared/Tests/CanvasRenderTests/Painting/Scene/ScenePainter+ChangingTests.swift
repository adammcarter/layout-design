import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// An item a change altered is painted in its own place in the order, cross-faded from how the
/// scene before drew it to how the scene after draws it: the two drawings are added together in
/// one layer (plus-lighter), the old at one minus the progress and the new at the progress, so
/// where both cover a pixel it stays exactly as covered and nothing behind shows through. A ring
/// stands clear of each item whose content changed.
struct ScenePainterChangingTests {
  private static func identifier(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  private static func painted(
    width: Int = 140,
    height: Int = 80,
    _ body: (CGContext) throws -> Void,
  ) throws -> Bitmap {
    var bitmap = Bitmap(width: width, height: height)
    try bitmap.drawFlipped { context in
      try body(context)
    }
    return bitmap
  }

  private static func text(
    _ words: String,
    at frame: Rect,
  ) -> SceneText {
    SceneText(text: words, role: .title, frame: frame, isCentered: true, isStruckThrough: false)
  }

  /// Box `a`, opaque red, with the words given across its middle.
  private static func box(
    saying words: String,
    frame: Rect = Rect(x: 10, y: 10, width: 100, height: 50),
  ) throws -> SceneShape {
    var box = try SceneSample.shape("a", frame: frame)
    box.texts = [Self.text(words, at: Rect(x: 20, y: 25, width: 80, height: 20))]
    return box
  }

  private static func changing(
    from before: DiagramScene,
    _ name: String = "a",
    at progress: Double,
  ) throws -> ChangingLooks {
    try ChangingLooks(before: before, progress: [identifier(name): progress])
  }

  @Test(arguments: [0.1, 0.25, 0.5, 0.75, 0.9])
  func `a box that only changed its text never dims where both drawings cover it`(
    progress: Double,
  ) throws {
    let before = try SceneSample.scene([Self.box(saying: "Payments")])
    let after = try SceneSample.scene([Self.box(saying: "Payments v2")])
    let plain = try Self.painted { context in
      ScenePainter(appearance: .light).paint(after, in: context)
    }
    let old = try Self.painted { context in
      ScenePainter(appearance: .light).paint(before, in: context)
    }

    let mid = try Self.painted { context in
      try ScenePainter(appearance: .light)
        .paint(after, in: context, changing: Self.changing(from: before, at: progress))
    }

    for (x, y) in [(14, 14), (105, 55), (60, 15), (15, 35)] {
      #expect(mid.pixel(x: x, y: y) == plain.pixel(x: x, y: y), "\(x), \(y)")
      #expect(mid.pixel(x: x, y: y).alpha == 255, "\(x), \(y)")
    }
    #expect(mid.bytes != plain.bytes)
    #expect(mid.bytes != old.bytes)
  }

  /// Pairs of one-item scenes, before and after, by what changed.
  struct Pair: Sendable, CustomTestStringConvertible {
    let name: String
    let item: String
    let scenes: @Sendable () throws -> (DiagramScene, DiagramScene)

    var testDescription: String {
      name
    }
  }

  static let pairs = [
    Pair(name: "a box's text", item: "a", scenes: {
      try (
        SceneSample.scene([box(saying: "Payments")]),
        SceneSample.scene([box(saying: "Payments v2")]),
      )
    }),
    Pair(name: "a box's frame", item: "a", scenes: {
      try (
        SceneSample.scene([box(saying: "A")]),
        SceneSample.scene([box(saying: "A", frame: Rect(x: 30, y: 20, width: 100, height: 50))]),
      )
    }),
    Pair(name: "an arrow's route, more points", item: "c", scenes: {
      let straight = try SceneSample.connector(
        points: [Point(x: 5, y: 30), Point(x: 130, y: 30)],
        line: SceneSample.line(width: 4),
      )
      let bent = try SceneSample.connector(
        points: [
          Point(x: 5, y: 30),
          Point(x: 60, y: 30),
          Point(x: 60, y: 60),
          Point(x: 130, y: 60),
        ],
        line: SceneSample.line(width: 4),
      )
      return (
        SceneSample.scene([], connectors: [straight]),
        SceneSample.scene([], connectors: [bent]),
      )
    }),
    Pair(name: "a note's card", item: "n", scenes: {
      try (
        SceneSample.scene(
          [],
          notes: [SceneSample.note(frame: Rect(x: 10, y: 10, width: 60, height: 40))],
        ),
        SceneSample.scene(
          [],
          notes: [SceneSample.note(frame: Rect(x: 10, y: 10, width: 100, height: 50))],
        ),
      )
    }),
  ]

  @Test(arguments: pairs)
  func `an altered item is painted as the scene before drew it at 0 and as after at 1`(
    pair: Pair,
  ) throws {
    let (before, after) = try pair.scenes()
    let painter = ScenePainter(appearance: .light)
    let old = try Self.painted { context in
      painter.paint(before, in: context)
    }
    let new = try Self.painted { context in
      painter.paint(after, in: context)
    }

    let start = try Self.painted { context in
      try painter.paint(after, in: context, changing: Self.changing(from: before, pair.item, at: 0))
    }
    let end = try Self.painted { context in
      try painter.paint(after, in: context, changing: Self.changing(from: before, pair.item, at: 1))
    }

    #expect(start.bytes == old.bytes)
    #expect(end.bytes == new.bytes)
    #expect(old.bytes != new.bytes)
  }

  @Test
  func `what only one drawing covers fades: the old out and the new in`() throws {
    let before = try SceneSample.scene([Self.box(saying: "A")])
    let after = try SceneSample.scene([
      Self.box(saying: "A", frame: Rect(x: 30, y: 20, width: 100, height: 50)),
    ])

    let mid = try Self.painted { context in
      try ScenePainter(appearance: .light)
        .paint(after, in: context, changing: Self.changing(from: before, at: 0.25))
    }

    #expect(abs(mid.pixel(x: 15, y: 15).alpha - 191) <= 2, "\(mid.pixel(x: 15, y: 15))")
    #expect(abs(mid.pixel(x: 125, y: 65).alpha - 64) <= 2, "\(mid.pixel(x: 125, y: 65))")
    #expect(mid.pixel(x: 60, y: 30).alpha == 255)
  }

  @Test(arguments: [0.25, 0.5, 0.75])
  func `a member of a group whose frame grew is painted over it as it is`(
    progress: Double,
  ) throws {
    let member = try SceneSample.shape(
      "m",
      frame: Rect(x: 20, y: 20, width: 40, height: 30),
      fill: SceneSample.blue,
    )
    let before = try SceneSample.scene([
      SceneSample.shape("g", form: .frame, frame: Rect(x: 5, y: 5, width: 70, height: 60)),
      member,
    ])
    let after = try SceneSample.scene([
      SceneSample.shape("g", form: .frame, frame: Rect(x: 5, y: 5, width: 120, height: 60)),
      member,
    ])
    let plain = try Self.painted { context in
      ScenePainter(appearance: .light).paint(after, in: context)
    }

    let mid = try Self.painted { context in
      try ScenePainter(appearance: .light)
        .paint(after, in: context, changing: Self.changing(from: before, "g", at: progress))
    }

    #expect(mid.pixel(x: 40, y: 35) == plain.pixel(x: 40, y: 35))
    #expect(mid.pixel(x: 40, y: 35) == Pixel(red: 0, green: 0, blue: 255, alpha: 255))
  }

  /// A card `f` with its picture area inside, in a scene of its own.
  private static func card() throws -> DiagramScene {
    let figure = try SceneFigure(
      id: Self.identifier("f"),
      frame: Rect(x: 10, y: 10, width: 100, height: 60),
      pictureFrame: Rect(x: 20, y: 20, width: 80, height: 40),
      title: nil,
    )
    return DiagramScene(
      shapes: [],
      connectors: [],
      notes: [],
      figures: [figure],
      bounds: figure.frame,
    )
  }

  @Test(arguments: [(0, 255), (0.5, 128), (1, 0)] as [(Double, Int)])
  func `a card whose source changed fades from its old picture to the pending one`(
    progress: Double,
    red: Int,
  ) throws {
    let scene = try Self.card()
    let old = try FigurePicture.drawn(FigurePDF.solid(width: 80, height: 40))
    let canvas = Pixel(ScenePainter(appearance: .light).canvasColor)
    let changing = try ChangingLooks(
      before: scene,
      pictures: [Self.identifier("f"): old],
      progress: [Self.identifier("f"): progress],
    )

    let bitmap = try Self.painted { context in
      ScenePainter(appearance: .light).paint(scene, in: context, changing: changing)
    }

    let middle = bitmap.pixel(x: 60, y: 40)
    let expected = (red * 255 + (255 - red) * canvas.red) / 255
    #expect(abs(middle.red - expected) <= 3, "\(middle)")
    #expect(middle.alpha == 255)
  }

  private static let blue = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)

  /// A zoom, the column on the ring right of the box (whose right edge is at 90), and columns
  /// either side of it that are clear.
  struct RingPlace: Sendable {
    var appearance = CanvasAppearance.light
    let zoom: Double
    let onRing: Int
    let offRing: [Int]
  }

  @Test(arguments: [
    RingPlace(zoom: 1, onRing: 96, offRing: [93, 99]),
    RingPlace(zoom: 2, onRing: 93, offRing: [91, 96]),
    RingPlace(appearance: .dark, zoom: 1, onRing: 96, offRing: [93, 99]),
  ])
  func `the ring stands clear of the box in grey, at its size on screen`(
    place: RingPlace,
  ) throws {
    let zoom = place.zoom
    let onRing = place.onRing
    let offRing = place.offRing
    let box = try SceneSample.shape("a", frame: Rect(x: 30, y: 20, width: 60, height: 30))
    let scene = SceneSample.scene([box])
    let changing = try ChangingLooks(before: scene, rings: [Self.identifier("a"): 1])

    let bitmap = try Self.painted { context in
      ScenePainter(appearance: place.appearance, accent: Self.blue, zoom: zoom)
        .paint(scene, in: context, changing: changing)
    }

    let ring = bitmap.pixel(x: onRing, y: 35)
    #expect(ring.alpha > 60, "\(ring)")
    #expect(abs(ring.red - ring.blue) <= 12, "\(ring)")
    #expect(abs(ring.green - ring.blue) <= 12, "\(ring)")
    for x in offRing {
      #expect(bitmap.pixel(x: x, y: 35).alpha == 0, "\(x)")
    }
  }

  @Test(arguments: [0.0, 0.5, 1.0])
  func `the ring is as opaque as its look, and none paints nothing past the item`(
    opacity: Double,
  ) throws {
    let box = try SceneSample.shape("a", frame: Rect(x: 30, y: 20, width: 60, height: 30))
    let scene = SceneSample.scene([box])
    let full = try Self.painted { context in
      try ScenePainter(appearance: .light)
        .paint(
          scene,
          in: context,
          changing: ChangingLooks(before: scene, rings: [Self.identifier("a"): 1]),
        )
    }

    let bitmap = try Self.painted { context in
      try ScenePainter(appearance: .light).paint(
        scene,
        in: context,
        changing: ChangingLooks(before: scene, rings: [Self.identifier("a"): opacity]),
      )
    }

    let alpha = Double(bitmap.pixel(x: 96, y: 35).alpha)
    let whole = Double(full.pixel(x: 96, y: 35).alpha)
    #expect(whole > 100)
    #expect(abs(alpha - whole * opacity) <= 3, "\(alpha)")
  }

  @Test
  func `a note and a card ring round their own cards`() throws {
    var scene = try Self.card()
    scene.notes = try [SceneSample.note(frame: Rect(x: 10, y: 100, width: 60, height: 30))]
    let rings = try [Self.identifier("f"): 1.0, Self.identifier("n"): 1.0]

    let bitmap = try Self.painted(height: 160) { context in
      ScenePainter(appearance: .light)
        .paint(scene, in: context, changing: ChangingLooks(before: scene, rings: rings))
    }

    #expect(bitmap.pixel(x: 116, y: 40).alpha > 100)
    #expect(bitmap.pixel(x: 76, y: 115).alpha > 100)
  }
}
