import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
@testable import CanvasView

/// A canvas over boxes `a`, `b` and `c` in an 800 by 600 window that is never shown, and the
/// hands that play its glides and its arrivals with no clock, for the tests of changes from
/// outside. Unless told otherwise the canvas takes the window as seen, and a motion's start is
/// drawn the moment the canvas waits for it, as the screen's next frame would.
@MainActor
struct ArrivalStage {
  static let size = CGSize(width: 800, height: 600)

  static let boxes: [String: Point] = [
    "a": Point(x: 0, y: 0),
    "b": Point(x: 300, y: 0),
    "c": Point(x: 0, y: 200),
  ]

  let view: CanvasScrollView
  let window: NSWindow
  let glide: GlideHand
  let arrival: GlideHand

  /// A stage showing the diagram, the boxes unless given, in a window with the screen's pixels
  /// per point unless given. Not drawing at once, a test draws by
  /// hand (`SceneDrawingView.drawFrame()`); not seeing the window, the canvas asks the window
  /// itself, which is never shown.
  init(
    _ diagram: Diagram? = nil,
    lessMotion: Bool = false,
    drawsAtOnce: Bool = true,
    seesWindow: Bool = true,
    backingScale: CGFloat? = nil,
  ) throws {
    let shown = try diagram ?? Self.diagram()
    let scene = DiagramScene(diagram: shown, measurer: CoreTextMeasurer())
    let view = CanvasScrollView(
      scene: scene,
      drawing: drawsAtOnce ? AtOnceDrawingView(scene: scene) : nil,
    )
    if seesWindow {
      view.isWindowSeen = { _ in
        true
      }
    }
    view.automaticallyAdjustsContentInsets = false
    view.contentInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
    view.prefersLessMotion = {
      lessMotion
    }
    let window = ScaledWindow(
      contentRect: NSRect(origin: .zero, size: Self.size),
      styleMask: [.borderless],
      backing: .buffered,
      defer: true,
    )
    window.scale = backingScale
    window.isReleasedWhenClosed = false
    window.contentView = view
    let glide = GlideHand()
    view.glidePlayer = { moveTo, end in
      glide.take(moveTo: moveTo, end: end)
    }
    let arrival = GlideHand()
    view.arrivalPlayer = { moveTo, end in
      arrival.take(moveTo: moveTo, end: end)
    }
    window.setContentSize(Self.size)
    view.setFrameSize(Self.size)
    view.layoutSubtreeIfNeeded()
    self.view = view
    self.window = window
    self.glide = glide
    self.arrival = arrival
  }

  /// The boxes, with more added at the places given.
  static func diagram(adding added: [String: Point] = [:]) throws -> Diagram {
    try DragStage.boxes(boxes.merging(added) { first, _ in
      first
    })
  }

  var looks: [ItemIdentifier: ItemLook] {
    view.drawing.looks
  }

  func look(of name: String) throws -> ItemLook? {
    try looks[ItemIdentifier(validating: name)]
  }

  /// How the items leaving are painted, from the scene before.
  var leavingLooks: [ItemIdentifier: ItemLook] {
    view.drawing.leaving.looks
  }

  func leavingLook(of name: String) throws -> ItemLook? {
    try leavingLooks[ItemIdentifier(validating: name)]
  }

  /// Whether the scene the canvas draws holds the named item.
  func draws(_ name: String) -> Bool {
    let scene = view.scene
    let names = scene.shapes.map(\.id.rawValue) + scene.notes.map(\.id.rawValue)
      + scene.figures.map(\.id.rawValue) + scene.connectors.map(\.id.rawValue)
    return names.contains(name)
  }

  func close() {
    window.close()
  }
}
