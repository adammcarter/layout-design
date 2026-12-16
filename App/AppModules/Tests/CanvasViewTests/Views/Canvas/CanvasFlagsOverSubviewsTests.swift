import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// An agent's flag shows over everything the drawing shows, as the window composes it: over the
/// items a change is taking away and over a redraw, held or part way.
@MainActor
struct CanvasFlagsOverSubviewsTests {
  private static func shape(
    _ name: String,
    _ frame: Rect,
    green: Bool = false,
  ) throws -> SceneShape {
    try SceneShape(
      id: ItemIdentifier(validating: name),
      form: .rectangle,
      frame: frame,
      cornerRadius: 0,
      fill: green
        ? DiagramColor(red: 0, green: 1, blue: 0, opacity: 1)
        : DiagramColor(red: 0.8, green: 0.8, blue: 0.8, opacity: 1),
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

  private static func scene(_ shapes: [SceneShape]) -> DiagramScene {
    var bounds: Rect?
    for shape in shapes {
      bounds = bounds?.union(shape.frame) ?? shape.frame
    }
    return DiagramScene(shapes: shapes, connectors: [], notes: [], bounds: bounds)
  }

  /// Box a at the top, a big green box g below it and box b at the bottom, with k off to the
  /// side so the area's top stays put.
  private static func before() throws -> DiagramScene {
    try scene([
      shape("a", Rect(x: 0, y: 0, width: 200, height: 60)),
      shape("g", Rect(x: -100, y: 100, width: 400, height: 300), green: true),
      shape("b", Rect(x: 0, y: 500, width: 200, height: 60)),
      shape("k", Rect(x: 400, y: 0, width: 20, height: 20)),
    ])
  }

  private static func flag() throws -> AgentFlag {
    try AgentFlag(
      agent: "agent-1",
      name: "Claude Code",
      color: .purple,
      items: [ItemIdentifier(validating: "a"), ItemIdentifier(validating: "b")],
    )
  }

  private static func drawing(of scene: DiagramScene) -> SceneDrawingView {
    let drawing = SceneDrawingView(scene: scene)
    drawing.appearance = NSAppearance(named: .aqua)
    drawing.setFrameSize(DiagramCanvas.contentSize(of: scene))
    return drawing
  }

  /// What the window would show of the drawing and every view over it, and the pixels per point.
  private static func composed(_ drawing: SceneDrawingView) throws -> (NSBitmapImageRep, Double) {
    let picture = try #require(drawing.bitmapImageRepForCachingDisplay(in: drawing.bounds))
    drawing.cacheDisplay(in: drawing.bounds, to: picture)
    return (picture, Double(picture.pixelsWide) / drawing.bounds.width)
  }

  /// Whether the pixel at the point of the scene, in the drawing of that scene, is the flag's
  /// purple.
  private static func isPurple(
    in drawing: SceneDrawingView,
    at point: CGPoint,
  ) throws -> Bool {
    let (picture, scale) = try composed(drawing)
    let origin = CanvasArea.rect(around: drawing.scene).origin
    let x = Int((point.x - origin.x) * scale)
    let y = Int((point.y - origin.y) * scale)
    let color = try #require(picture.colorAt(x: x, y: y)?.usingColorSpace(.sRGB))
    let (red, green, blue) = (color.redComponent, color.greenComponent, color.blueComponent)
    return red > 0.4 && blue > 0.4 && green < 0.47
  }

  /// A small picture all green, as a redraw's pictures of green would be.
  private static func greenPicture() throws -> CGImage {
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    let context = try #require(CGContext(
      data: nil,
      width: 8,
      height: 8,
      bitsPerComponent: 8,
      bytesPerRow: 0,
      space: space,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
    ))
    context.setFillColor(CGColor(srgbRed: 0, green: 1, blue: 0, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
    return try #require(context.makeImage())
  }

  @Test
  func `the flags are painted by the view on top of the others`() throws {
    let drawing = try Self.drawing(of: Self.before())

    #expect(drawing.subviews.last is FlagsView)
    #expect(Array(drawing.subviews.suffix(3)) == [
      drawing.leaving,
      drawing.redraw,
      drawing.flagsView,
    ])
  }

  @Test
  func `a tab gliding over an item leaving shows over it`() throws {
    let before = try Self.before()
    let after = try Self.scene([
      Self.shape("b", Rect(x: 0, y: 500, width: 200, height: 60)),
      Self.shape("k", Rect(x: 400, y: 0, width: 20, height: 20)),
    ])
    let drawing = Self.drawing(of: before)
    drawing.flags = try [Self.flag()]
    drawing.settleFlags()

    drawing.scene = after
    drawing.setFrameSize(DiagramCanvas.contentSize(of: after))
    drawing.passFlags(FlagMotion.travelTime / 2)
    drawing.leaving.hold(before, pictures: [:], over: after)
    drawing.leaving.looks = try [
      ItemIdentifier(validating: "a"): ItemLook(opacity: 1, scale: 1),
      ItemIdentifier(validating: "g"): ItemLook(opacity: 1, scale: 1),
    ]

    // Half way from a's tab, its top at -23.5, to b's, at 476.5: its top at 226.5, over g; 3
    // points in from its left end at -7, short of the name.
    #expect(try Self.isPurple(in: drawing, at: CGPoint(x: -4, y: 235)))
  }

  @Test(arguments: [false, true])
  func `a tab at rest shows over a redraw, held or part way`(isPlaying: Bool) throws {
    let scene = try Self.before()
    let drawing = Self.drawing(of: scene)
    drawing.flags = try [Self.flag()]
    drawing.settleFlags()

    drawing.redraw.hold(scene, pictures: [:], over: scene)
    if isPlaying {
      let green = try Self.greenPicture()
      drawing.redraw.play(RedrawPictures(
        before: green,
        after: green,
        area: CanvasArea.rect(around: scene),
      ))
      drawing.redraw.progress = 0.5
    }

    #expect(try Self.isPurple(in: drawing, at: CGPoint(x: -4, y: -14.5)))
  }
}
