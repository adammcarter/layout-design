import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// The items leaving paint their icons through the store they are handed: each made once,
/// whatever frames draw it.
@MainActor
struct LeavingItemsViewSymbolsTests {
  /// A box per icon, side by side, each icon in the colour given, or the app's own.
  private static func scene(
    _ icons: [DiagramIcon],
    color: DiagramColor? = nil,
  ) throws -> DiagramScene {
    let boxes = try icons.enumerated().map { index, icon in
      let frame = Rect(x: Double(index) * 60, y: 0, width: 50, height: 40)
      return try SceneShape(
        id: ItemIdentifier(validating: "b\(index)"),
        form: .rectangle,
        frame: frame,
        cornerRadius: 0,
        fill: nil,
        outline: DiagramStroke(color: nil, width: 0, pattern: .solid),
        hasBase: false,
        icon: SceneIcon(
          icon: icon,
          color: color,
          frame: Rect(x: Double(index) * 60 + 10, y: 10, width: 20, height: 20),
        ),
        texts: [],
        badge: nil,
      )
    }
    var bounds = boxes[0].frame
    for box in boxes {
      bounds = bounds.union(box.frame)
    }
    return DiagramScene(shapes: boxes, connectors: [], notes: [], bounds: bounds)
  }

  /// Draws the view once, as the Mac draws it into the window.
  private static func draw(_ view: NSView) throws {
    let representation = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
    view.cacheDisplay(in: view.bounds, to: representation)
  }

  @Test(arguments: [1, 5])
  func `drawing frames of three leaving icons makes three images in all`(frames: Int) throws {
    let maker = MockSymbolMaker()
    let before = try Self.scene([.person, .cloud, .cylinder])
    let view = LeavingItemsView()
    view.symbols = SymbolImages(maker: maker)
    view.appearance = NSAppearance(named: .aqua)
    view.hold(before, pictures: [:], over: before)
    view.looks = Dictionary(
      uniqueKeysWithValues: before.shapes.map { shape in
        (shape.id, ItemLook(opacity: 1, scale: 1))
      },
    )

    for _ in 0 ..< frames {
      try Self.draw(view)
    }

    #expect(maker.keys.count == 3)
  }

  @Test
  func `the drawing hands its own store to the items leaving`() {
    let store = SymbolImages(maker: MockSymbolMaker())

    let view = SceneDrawingView(scene: DiagramScene(
      shapes: [],
      connectors: [],
      notes: [],
      bounds: Rect(x: 0, y: 0, width: 10, height: 10),
    ), symbols: store)

    #expect(view.leaving.symbols === store)
  }
}
