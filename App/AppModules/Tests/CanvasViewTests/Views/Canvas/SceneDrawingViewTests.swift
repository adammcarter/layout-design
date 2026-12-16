import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

@MainActor
struct SceneDrawingViewTests {
  private static let scene = DiagramScene(
    shapes: [],
    connectors: [],
    notes: [],
    bounds: Rect(x: 0, y: 0, width: 40, height: 40),
  )

  @Test(
    arguments: [
      (NSAppearance.Name.aqua, CanvasAppearance.light),
      (.darkAqua, .dark),
    ],
  )
  func `the view draws for its effective appearance`(
    name: NSAppearance.Name,
    expected: CanvasAppearance,
  ) {
    let view = SceneDrawingView(scene: Self.scene)
    view.appearance = NSAppearance(named: name)

    #expect(view.canvasAppearance == expected)
  }

  @Test(arguments: [NSAppearance.Name.aqua, .darkAqua])
  func `the view paints the canvas colour for its appearance`(name: NSAppearance.Name) throws {
    let view = SceneDrawingView(scene: Self.scene)
    view.appearance = NSAppearance(named: name)
    view.frame = CGRect(x: 0, y: 0, width: 120, height: 120)
    let representation = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))

    view.cacheDisplay(in: view.bounds, to: representation)

    let drawn = try #require(representation.colorAt(x: 4, y: 4)?.usingColorSpace(.sRGB))
    let expected =
      try #require(NSColor(cgColor: ScenePainter(appearance: view.canvasAppearance).canvasColor))
    #expect(abs(drawn.redComponent - expected.redComponent) < 0.01)
    #expect(abs(drawn.blueComponent - expected.blueComponent) < 0.01)
  }

  @Test(arguments: [0.25, 0.5, 1])
  func `a selected shape's ring keeps its size on screen at the canvas's zoom`(
    zoom: Double,
  ) throws {
    // An invisible box 100 by 40 at the origin, so its right edge is 140 into the drawing.
    let box = try SceneShape(
      id: ItemIdentifier(validating: "a"),
      form: .rectangle,
      frame: Rect(x: 0, y: 0, width: 100, height: 40),
      cornerRadius: 0,
      fill: nil,
      outline: DiagramStroke(color: nil, width: 0, pattern: .solid),
      hasBase: false,
      icon: nil,
      texts: [],
      badge: nil,
      isSelected: true,
    )
    let scene = DiagramScene(shapes: [box], connectors: [], notes: [], bounds: box.frame)
    let canvas = CanvasScrollView.laidOut(scene: scene)
    canvas.appearance = NSAppearance(named: .aqua)
    canvas.magnification = zoom
    let drawing = canvas.drawing
    let representation =
      try #require(drawing.bitmapImageRepForCachingDisplay(in: drawing.bounds))

    drawing.cacheDisplay(in: drawing.bounds, to: representation)

    // The cache is drawn at the zoom, in pixels: so many to a point of the drawing, and so
    // many to a point on screen.
    let perPoint = Double(representation.pixelsWide) / drawing.bounds.width
    let onScreen = perPoint / zoom

    // Along the box's middle row, out from its right edge: canvas, then the ring.
    let canvasColor = try #require(
      NSColor(cgColor: ScenePainter(appearance: .light).canvasColor)?.usingColorSpace(.sRGB),
    )
    let edge = Int(140 * perPoint)
    let isRing = try (edge ..< representation.pixelsWide).map { x in
      let drawn = try #require(
        representation.colorAt(x: x, y: Int(60 * perPoint))?.usingColorSpace(.sRGB),
      )
      return abs(drawn.redComponent - canvasColor.redComponent) > 0.1
        || abs(drawn.greenComponent - canvasColor.greenComponent) > 0.1
        || abs(drawn.blueComponent - canvasColor.blueComponent) > 0.1
    }
    let start = try #require(isRing.firstIndex(of: true))
    let length = isRing[start...].prefix { isPainted in
      isPainted
    }.count
    #expect(Double(start) == 3 * onScreen)
    #expect(Double(length) == 2 * onScreen)
  }

  @Test
  func `the view paints a figure's picture handed in by its id`() throws {
    let figure = try SceneFigure(
      id: ItemIdentifier(validating: "f"),
      frame: Rect(x: 0, y: 0, width: 100, height: 100),
      pictureFrame: Rect(x: 10, y: 10, width: 80, height: 80),
      title: nil,
    )
    let scene = DiagramScene(
      shapes: [],
      connectors: [],
      notes: [],
      figures: [figure],
      bounds: figure.frame,
    )
    let view = SceneDrawingView(scene: scene)
    view.appearance = NSAppearance(named: .aqua)
    view.frame = CGRect(origin: .zero, size: DiagramCanvas.contentSize(of: scene))
    view.pictures = try [figure.id: .drawn(FigurePDFPage.solid(width: 80, height: 80))]
    let representation = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))

    view.cacheDisplay(in: view.bounds, to: representation)

    let perPoint = Double(representation.pixelsWide) / view.bounds.width
    let middle = Int(90 * perPoint)
    let drawn = try #require(
      representation.colorAt(x: middle, y: middle)?.usingColorSpace(.sRGB),
    )
    #expect(drawn.redComponent > 0.9)
    #expect(drawn.greenComponent < 0.3)
    #expect(drawn.blueComponent < 0.3)
  }

  @Test(arguments: [true, false])
  func `only different pictures ask for a redraw`(isDifferent: Bool) throws {
    let identifier = try ItemIdentifier(validating: "f")
    let view = RedrawCountingView(scene: Self.scene)
    view.pictures = [identifier: .failed("first")]
    let before = view.redrawRequests

    view.pictures = [identifier: .failed(isDifferent ? "second" : "first")]

    #expect(view.redrawRequests - before == (isDifferent ? 1 : 0))
  }

  @Test(arguments: [true, false])
  func `only a different scene asks for a redraw`(isDifferent: Bool) {
    let view = RedrawCountingView(scene: Self.scene)

    let other = DiagramScene(shapes: [], connectors: [], notes: [], bounds: nil)
    view.scene = isDifferent ? other : Self.scene

    #expect(view.redrawRequests == (isDifferent ? 1 : 0))
  }
}

/// Counts the redraws the view asks for. AppKit only reports `needsDisplay` for a view in a
/// window that is on screen, so a test reads the request itself.
private final class RedrawCountingView: SceneDrawingView {
  private(set) var redrawRequests = 0

  override var needsDisplay: Bool {
    get {
      super.needsDisplay
    }
    set {
      if newValue {
        redrawRequests += 1
      }
      super.needsDisplay = newValue
    }
  }
}
