import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// The zoom's request to show items, as a line of Recent Changes asks: the canvas glides to them
/// at the zoom it has, unless they are wholly in view, and the change ring plays round each once.
@MainActor
struct CanvasShowItemTests {
  /// A canvas over boxes in an 800 by 600 window that is never shown, the zoom that reads it, and
  /// the hands that play its glides and its rings.
  @MainActor
  private struct Stage {
    static let size = CGSize(width: 800, height: 600)

    let view: CanvasScrollView
    let zoom: CanvasZoom
    let window: NSWindow
    let hand: GlideHand
    let rings: GlideHand

    init(
      _ diagram: Diagram,
      lessMotion: Bool = false,
    ) {
      let scene = DiagramScene(diagram: diagram, measurer: CoreTextMeasurer())
      let view = CanvasScrollView(scene: scene, drawing: AtOnceDrawingView(scene: scene))
      view.isWindowSeen = { _ in
        true
      }
      view.automaticallyAdjustsContentInsets = false
      view.contentInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
      view.prefersLessMotion = {
        lessMotion
      }
      let window = NSWindow(
        contentRect: NSRect(origin: .zero, size: Self.size),
        styleMask: [.borderless],
        backing: .buffered,
        defer: true,
      )
      window.isReleasedWhenClosed = false
      window.contentView = view
      let zoom = CanvasZoom()
      zoom.attach(to: view)
      let hand = GlideHand()
      view.glidePlayer = { moveTo, end in
        hand.take(moveTo: moveTo, end: end)
      }
      let rings = GlideHand()
      view.unseenPlayer = { moveTo, end in
        rings.take(moveTo: moveTo, end: end)
      }
      window.setContentSize(Self.size)
      view.setFrameSize(Self.size)
      view.layoutSubtreeIfNeeded()
      view.following = .person
      self.view = view
      self.zoom = zoom
      self.window = window
      self.hand = hand
      self.rings = rings
    }

    /// Whether the ring round the item shows once its run is 0.3 s in.
    func isRinging(_ name: String) throws -> Bool {
      rings.move(to: 0.3)
      return try view.drawing.unseenRings[ItemIdentifier(validating: name)] != nil
    }

    func frame(of name: String) throws -> Rect {
      try #require(view.scene.shapes.first { $0.id.rawValue == name }).frame
    }

    func close() {
      window.close()
    }
  }

  /// Two boxes the window shows, one far to the right that it does not, and an arrow from the
  /// first to the far one.
  private static func diagram() throws -> Diagram {
    try DragStage.boxes([
      "a": Point(x: 0, y: 0),
      "b": Point(x: 300, y: 0),
      "far": Point(x: 1500, y: 0),
    ]).applying([
      .addConnector(DiagramConnector(
        id: ItemIdentifier(validating: "a--far"),
        from: ItemIdentifier(validating: "a"),
        to: ItemIdentifier(validating: "far"),
        label: "",
        subtitle: "",
        line: DiagramStroke(color: nil, width: 1, pattern: .solid),
        startHead: nil,
        endHead: .filled,
        badge: nil,
        isCrossedOut: false,
        presetName: nil,
      )),
    ])
  }

  private static func visible(
    _ frame: Rect,
    in area: Rect,
  ) -> Bool {
    frame.minX >= area.minX && frame.maxX <= area.maxX
      && frame.minY >= area.minY && frame.maxY <= area.maxY
  }

  @Test
  func `a box out of view is glided to at the same zoom and rings once the glide ends`() throws {
    let stage = try Stage(Self.diagram())
    let zoom = stage.view.magnification

    try stage.zoom.show([ItemIdentifier(validating: "far")])

    #expect(stage.view.isGliding)
    #expect(!stage.rings.isHolding)
    stage.hand.end()
    #expect(try Self.visible(stage.frame(of: "far"), in: stage.view.visibleArea))
    #expect(stage.view.magnification == zoom)
    #expect(try stage.isRinging("far"))
    #expect(stage.zoom.unseenChanges == 0)
    stage.close()
  }

  @Test
  func `a box wholly in view stays where it is and rings at once`() throws {
    let stage = try Stage(Self.diagram())
    let shown = stage.view.contentView.bounds.origin

    try stage.zoom.show([ItemIdentifier(validating: "b")])

    #expect(!stage.view.isGliding)
    #expect(stage.view.contentView.bounds.origin == shown)
    #expect(try stage.isRinging("b"))
    stage.close()
  }

  @Test
  func `with less motion the view jumps to the box, which still rings`() throws {
    let stage = try Stage(Self.diagram(), lessMotion: true)

    try stage.zoom.show([ItemIdentifier(validating: "far")])

    #expect(!stage.view.isGliding)
    #expect(!stage.hand.isHolding)
    #expect(try Self.visible(stage.frame(of: "far"), in: stage.view.visibleArea))
    #expect(try stage.isRinging("far"))
    stage.close()
  }

  @Test
  func `two items in view both ring`() throws {
    let stage = try Stage(Self.diagram())

    try stage.zoom.show([ItemIdentifier(validating: "a"), ItemIdentifier(validating: "b")])

    #expect(!stage.view.isGliding)
    #expect(try stage.isRinging("a"))
    #expect(try stage.isRinging("b"))
    stage.close()
  }

  @Test
  func `items too far apart for the window keep the zoom`() throws {
    let stage = try Stage(Self.diagram(), lessMotion: true)
    let zoom = stage.view.magnification

    try stage.zoom.show([ItemIdentifier(validating: "a"), ItemIdentifier(validating: "far")])

    #expect(stage.view.magnification == zoom)
    stage.close()
  }

  @Test
  func `an item the scene no longer holds does nothing`() throws {
    let stage = try Stage(Self.diagram())
    let shown = stage.view.contentView.bounds.origin

    try stage.zoom.show([ItemIdentifier(validating: "gone")])

    #expect(!stage.view.isGliding)
    #expect(!stage.rings.isHolding)
    #expect(stage.view.contentView.bounds.origin == shown)
    stage.close()
  }
}
