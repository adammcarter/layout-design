import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// The drawing paints its icons, and those of the scene a change cross-fades from, through its
/// store of symbol images: each made once, whatever frames draw it.
@MainActor
struct SceneDrawingViewSymbolsTests {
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

  private static func view(
    _ scene: DiagramScene,
    maker: MockSymbolMaker,
  ) -> SceneDrawingView {
    let view = SceneDrawingView(scene: scene, symbols: SymbolImages(maker: maker))
    view.appearance = NSAppearance(named: .aqua)
    view.frame = CGRect(x: 0, y: 0, width: 240, height: 120)
    return view
  }

  @Test(arguments: [1, 5])
  func `drawing frames of a scene of three icons makes three images in all`(
    frames: Int,
  ) throws {
    let maker = MockSymbolMaker()
    let view = try Self.view(Self.scene([.person, .cloud, .cylinder, .cloud]), maker: maker)

    for _ in 0 ..< frames {
      try Self.draw(view)
    }

    #expect(maker.keys.count == 3)
  }

  @Test
  func `a cross-fade's scene before has its icons made once over every frame`() throws {
    let maker = MockSymbolMaker()
    let after = try Self.scene([.person, .cloud, .cylinder])
    let view = Self.view(after, maker: maker)
    view.changing = try ChangingLooks(
      before: Self.scene(
        [.person, .cloud, .cylinder],
        color: DiagramColor(red: 0, green: 0, blue: 1, opacity: 1),
      ),
      progress: [after.shapes[0].id: 0.5],
    )

    for _ in 0 ..< 5 {
      try Self.draw(view)
    }

    #expect(maker.keys.count == 6)
  }

  @Test
  func `a box arriving unseen has its icon made by the first frame, never during the motion`(
  ) throws {
    let maker = MockSymbolMaker()
    let view = try Self.view(Self.scene([.person]), maker: maker)
    try Self.draw(view)
    let arriving = try Self.scene([.person, .tray])
    let box = arriving.shapes[1].id

    view.scene = arriving
    view.looks = [box: ItemLook(opacity: 0, scale: 1)]
    try Self.draw(view)
    let atStart = maker.keys.count
    for step in 1 ... 5 {
      view.looks = [box: ItemLook(opacity: Double(step) / 5, scale: 1)]
      try Self.draw(view)
    }

    #expect(atStart == 2)
    #expect(maker.keys.count == 2)
  }

  @Test
  func `a group frame leaving beneath the drawing has its icon made through the store`(
  ) throws {
    let maker = MockSymbolMaker()
    let after = try Self.scene([.person])
    var before = try Self.scene([.person, .cloud])
    before.shapes[1].form = .frame
    let view = Self.view(after, maker: maker)
    view.leaving.hold(before, pictures: [:], over: after)
    view.leaving.looks = [before.shapes[1].id: ItemLook(opacity: 0.5, scale: 1)]

    for _ in 0 ..< 3 {
      try Self.draw(view)
    }

    #expect(maker.keys.count == 2)
  }
}
