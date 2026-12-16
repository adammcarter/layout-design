import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// The view over the drawing that paints the items a change is taking away, from the scene
/// before, wherever they lay, even past the new drawing's edge; it takes no clicks.
@MainActor
struct LeavingItemsViewTests {
  /// A card 100 by 100 at the origin with its picture inside, alone in the scene before.
  private static func before() throws -> (DiagramScene, SceneFigure) {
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
    return (scene, figure)
  }

  /// A scene after whose area lies below and to the right of the card.
  private static let after = DiagramScene(
    shapes: [],
    connectors: [],
    notes: [],
    bounds: Rect(x: 200, y: 200, width: 40, height: 40),
  )

  @Test
  func `it lies over the scene before's area, wherever the scene after's begins`() throws {
    let (before, _) = try Self.before()
    let view = LeavingItemsView()

    view.hold(before, pictures: [:], over: Self.after)

    // The area before is -40 to 140 each way; the area after begins at 160.
    #expect(view.frame == CGRect(x: -200, y: -200, width: 180, height: 180))
  }

  @Test
  func `it paints a leaving card with the picture it holds, where the card was`() throws {
    let (before, figure) = try Self.before()
    let view = LeavingItemsView()
    view.appearance = NSAppearance(named: .aqua)
    let picture = try FigurePicture.drawn(FigurePDFPage.solid(width: 80, height: 80))
    view.hold(before, pictures: [figure.id: picture], over: Self.after)
    view.looks = [figure.id: ItemLook(opacity: 1, scale: 1)]
    let representation = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))

    view.cacheDisplay(in: view.bounds, to: representation)

    let perPoint = Double(representation.pixelsWide) / view.bounds.width
    let middle = Int(90 * perPoint)
    let drawn = try #require(representation.colorAt(x: middle, y: middle)?.usingColorSpace(.sRGB))
    #expect(drawn.redComponent > 0.9)
    #expect(drawn.greenComponent < 0.3)
    #expect(drawn.blueComponent < 0.3)
  }

  @Test(arguments: [true, false])
  func `it shows only while something leaves, and never takes a click`(isLeaving: Bool) throws {
    let (before, figure) = try Self.before()
    let view = LeavingItemsView()
    view.hold(before, pictures: [:], over: Self.after)

    view.looks = isLeaving ? [figure.id: ItemLook(opacity: 1, scale: 1)] : [:]

    #expect(view.isHidden == !isLeaving)
    #expect(view.hitTest(NSPoint(x: 50, y: 50)) == nil)
  }
}
