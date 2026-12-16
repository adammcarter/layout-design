import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// The grid as the window shows it, the scroll view drawn whole: dots wherever the canvas colour
/// shows, in the drawing and in the room past it, in step across the drawing's edge, anchored to
/// the scene, through a redraw, and none at all with the grid off.
@MainActor
struct CanvasGridTests {
  /// A canvas in an 800 by 600 window that is never shown, at two pixels a point.
  @MainActor
  struct Stage {
    let view: CanvasScrollView
    let window: ScaledWindow

    init(
      _ scene: DiagramScene,
      grid: CanvasGrid?,
      topInset: CGFloat = 0,
      backdrop: GridBackdropView? = nil,
    ) {
      let view = CanvasScrollView(scene: scene, backdrop: backdrop)
      view.isWindowSeen = { _ in
        true
      }
      view.prefersLessMotion = {
        true
      }
      view.automaticallyAdjustsContentInsets = false
      view.contentInsets = NSEdgeInsets(top: topInset, left: 0, bottom: 0, right: 0)
      let window = ScaledWindow(
        contentRect: NSRect(x: 0, y: 0, width: 800, height: 600),
        styleMask: [.borderless],
        backing: .buffered,
        defer: true,
      )
      window.scale = 2
      window.isReleasedWhenClosed = false
      window.contentView = view
      window.setContentSize(CGSize(width: 800, height: 600))
      view.setFrameSize(CGSize(width: 800, height: 600))
      view.layoutSubtreeIfNeeded()
      view.grid = grid
      self.view = view
      self.window = window
    }

    /// What the window shows.
    func picture() throws -> NSBitmapImageRep {
      let picture = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
      view.cacheDisplay(in: view.bounds, to: picture)
      return picture
    }

    /// The point of the scroll view over the scene's point.
    func onCanvas(_ point: Point) -> CGPoint {
      let drawing = view.drawing
      let inDrawing = CanvasArea.viewRect(
        of: Rect(x: point.x, y: point.y, width: 0, height: 0),
        in: drawing.scene,
      ).origin
      return drawing.convert(inDrawing, to: view)
    }

    /// The red, green and blue of the four pixels that meet at the scene's point, summed, 0 to 255
    /// each.
    func level(
      at point: Point,
      in picture: NSBitmapImageRep,
    ) throws -> Int {
      let spot = onCanvas(point)
      let scale = Double(picture.pixelsWide) / view.bounds.width
      let top = view.isFlipped ? spot.y : view.bounds.height - spot.y
      let column = Int((spot.x * scale).rounded())
      let row = Int((top * scale).rounded())
      try #require(column >= 1 && row >= 1)
      try #require(column < picture.pixelsWide - 1 && row < picture.pixelsHigh - 1)
      var level = 0.0
      for (x, y) in [(column - 1, row - 1), (column, row - 1), (column - 1, row), (column, row)] {
        let color = try #require(picture.colorAt(x: x, y: y)?.usingColorSpace(.sRGB))
        level += (color.redComponent + color.greenComponent + color.blueComponent) * 255
      }
      return Int(level.rounded())
    }

    /// The level of the canvas colour as the picture shows it: half way between dots near the
    /// window's top-left corner, where nothing else is.
    func canvasLevel(in picture: NSBitmapImageRep) throws -> Int {
      let drawing = view.drawing
      let corner = CanvasArea.scenePoint(
        at: drawing.convert(CGPoint(x: 20, y: 20), from: view),
        in: drawing.scene,
      )
      let spacing = CanvasGrid.standard.spacing(atZoom: Double(view.magnification))
      let middle = { (value: Double) in
        (value / spacing).rounded(.down) * spacing + spacing / 2
      }
      return try level(at: Point(x: middle(corner.x), y: middle(corner.y)), in: picture)
    }

    /// How far from the canvas colour the picture is round the scene's point, darker or lighter:
    /// the four pixels that meet there, their red, green and blue, on average.
    func contrast(
      at point: Point,
      in picture: NSBitmapImageRep,
    ) throws -> Int {
      try abs(level(at: point, in: picture) - canvasLevel(in: picture)) / 4
    }

    /// Whether a dot shows at the scene's point.
    func showsDot(
      at point: Point,
      in picture: NSBitmapImageRep,
    ) throws -> Bool {
      try contrast(at: point, in: picture) > 60
    }
  }

  static func shape(
    _ name: String,
    _ frame: Rect,
  ) throws -> SceneShape {
    try SceneShape(
      id: ItemIdentifier(validating: name),
      form: .rectangle,
      frame: frame,
      cornerRadius: 0,
      fill: DiagramColor(red: 0.2, green: 0.4, blue: 0.9, opacity: 1),
      outline: DiagramStroke(
        color: DiagramColor(red: 0, green: 0, blue: 0, opacity: 0),
        width: 0,
        pattern: .solid,
      ),
      hasBase: true,
      icon: nil,
      texts: [],
      badge: nil,
    )
  }

  static func scene(_ shapes: [SceneShape]) -> DiagramScene {
    var bounds: Rect?
    for shape in shapes {
      bounds = bounds?.union(shape.frame) ?? shape.frame
    }
    return DiagramScene(shapes: shapes, connectors: [], notes: [], bounds: bounds)
  }

  /// A box from 0 to 120 across and 0 to 60 down: the drawing runs from -40 to 160 and -40 to 100.
  static func small() throws -> DiagramScene {
    try scene([shape("a", Rect(x: 0, y: 0, width: 120, height: 60))])
  }

  private static let empty = DiagramScene(shapes: [], connectors: [], notes: [], bounds: nil)

  /// The scene's points on the rows, every 20 units from one end to the other, and the points
  /// half way between.
  static func row(
    _ y: Double,
    from start: Double,
    to end: Double,
  ) -> (dots: [Point], between: [Point]) {
    let dots = stride(from: start, through: end, by: 20).map { x in
      Point(x: x, y: y)
    }
    return (dots, dots.dropLast().map { point in
      Point(x: point.x + 10, y: point.y + 10)
    })
  }

  @Test(arguments: [0.0, 52])
  func `dots run on in step across the drawing's edge into the room past it`(
    topInset: Double,
  ) throws {
    let stage = try Stage(Self.small(), grid: .standard, topInset: topInset)
    let picture = try stage.picture()

    // Rows in the room above, along the drawing's top edge, inside the margin and through the
    // box's row, each from the room on the left, across the drawing, to the room on the right.
    for y in [-100.0, -40, -20, 120] {
      let (dots, between) = Self.row(y, from: -200, to: 340)
      for point in dots where !(point.x > 0 && point.x < 120 && point.y >= 0 && point.y <= 60) {
        #expect(try stage.showsDot(at: point, in: picture), "\(point)")
      }
      for point in between {
        #expect(try stage.contrast(at: point, in: picture) < 10, "\(point)")
      }
    }
  }

  @Test
  func `a dot on the drawing's edge is whole, half from the drawing and half from the room`(
  ) throws {
    let stage = try Stage(Self.small(), grid: .standard)
    let picture = try stage.picture()

    for edge in [
      Point(x: -40, y: -20),
      Point(x: 160, y: -20),
      Point(x: 40, y: -40),
      Point(x: 40, y: 100),
    ] {
      let outside = try stage.contrast(at: Point(x: edge.x - 0.5, y: edge.y - 0.5), in: picture)
      let inside = try stage.contrast(at: Point(x: edge.x + 0.5, y: edge.y + 0.5), in: picture)
      #expect(try stage.showsDot(at: edge, in: picture), "\(edge)")
      #expect(abs(outside - inside) < 25, "\(edge): \(outside) against \(inside)")
    }
  }

  @Test
  func `an empty document shows dots in its drawing and all round it`() throws {
    let stage = Stage(Self.empty, grid: .standard)
    let picture = try stage.picture()

    for y in [-60.0, 0, 40, 80, 140] {
      let (dots, between) = Self.row(y, from: -160, to: 240)
      for point in dots {
        #expect(try stage.showsDot(at: point, in: picture), "\(point)")
      }
      for point in between {
        #expect(try stage.contrast(at: point, in: picture) < 10, "\(point)")
      }
    }
  }

  @Test
  func `at 10% only every 8th dot shows, in the drawing and past it`() throws {
    let stage = try Stage(Self.small(), grid: .standard)
    stage.view.magnification = 0.1
    stage.view.layoutSubtreeIfNeeded()
    let picture = try stage.picture()

    for x in stride(from: -1280.0, through: 1280, by: 160) {
      #expect(try stage.showsDot(at: Point(x: x, y: -160), in: picture), "\(x)")
      #expect(try stage.contrast(at: Point(x: x + 80, y: -160), in: picture) < 10, "\(x + 80)")
    }
  }

  @Test
  func `a dot keeps its place in the scene when the scene grows up and to the left`() throws {
    let stage = try Stage(Self.small(), grid: .standard)

    // The new box takes the bounds 210 left and 190 up: no whole number of steps.
    try stage.view.show(
      Self.scene([Self.shape("a", Rect(x: 0, y: 0, width: 120, height: 60)), Self.shape(
        "b",
        Rect(x: -210, y: -190, width: 40, height: 40),
      )]),
      change: nil,
    )
    stage.view.layoutSubtreeIfNeeded()
    let picture = try stage.picture()

    for y in [-120.0, -20, 120] {
      let (dots, between) = Self.row(y, from: -160, to: 300)
      for point in dots where !(point.x > 0 && point.x < 120 && point.y >= 0 && point.y <= 60) {
        #expect(try stage.showsDot(at: point, in: picture), "\(point)")
      }
      for point in between {
        #expect(try stage.contrast(at: point, in: picture) < 10, "\(point)")
      }
    }
  }

  @Test
  func `with the grid off the window shows exactly what it showed with none`() throws {
    let never = try Stage(Self.small(), grid: nil).picture()
    let offAgain = try Stage(Self.small(), grid: .standard)
    _ = try offAgain.picture()
    offAgain.view.grid = nil
    let off = try offAgain.picture()

    #expect(try RedrawStage.largestDifference(never, off) == 0)
    let stage = try Stage(Self.small(), grid: nil)
    #expect(try stage.contrast(at: Point(x: -100, y: -100), in: never) < 10)
    #expect(try stage.contrast(at: Point(x: -20, y: -20), in: never) < 10)
  }

  @Test
  func `a redraw held with the grid off shows exactly what the window shows with none`() throws {
    let scene = try Self.small()
    let plain = try Stage(scene, grid: nil).picture()
    let stage = Stage(scene, grid: nil)

    stage.view.holdRedraw(from: scene, pictures: [:])

    #expect(!stage.view.drawing.redraw.isHidden)
    let held = try stage.picture()
    #expect(try RedrawStage.largestDifference(plain, held) == 0)
    #expect(try stage.contrast(at: Point(x: -20, y: -20), in: held) < 10)
  }

  @Test(arguments: [false, true])
  func `the dots stay through a redraw, held and part way`(isPlaying: Bool) throws {
    let before = try Self.small()
    let after = try Self.scene([Self.shape("a", Rect(x: 40, y: 20, width: 120, height: 60))])
    let stage = Stage(before, grid: .standard)
    stage.view.drawing.scene = after
    stage.view.holdRedraw(from: before, pictures: [:])
    if isPlaying {
      #expect(stage.view.startRedraw())
      stage.view.drawing.redraw.progress = 0.5
    }
    #expect(!stage.view.drawing.redraw.isHidden)

    let picture = try stage.picture()

    for point in [
      Point(x: -20, y: -20),
      Point(x: 20, y: 100),
      Point(x: 180, y: 0),
      Point(x: -100, y: -100),
    ] {
      #expect(try stage.showsDot(at: point, in: picture), "\(point)")
    }
    #expect(try stage.contrast(at: Point(x: -10, y: -10), in: picture) < 10)
  }
}
