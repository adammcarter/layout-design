import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import SwiftUI

/// The canvas: a scene drawn for the current appearance, in the system's scrolling view. It
/// fills the room it is given. Two fingers pan, past the scene on every side until only a strip
/// of it is left in view, and a pinch zooms; it opens at actual size, with the scene in the
/// middle where it fits and from its top-left corner where it does not. It takes the keyboard
/// focus and answers the system's Edit menu from the window's diagram.
public struct DiagramCanvas: View {
  let scene: DiagramScene
  let outsideChange: OutsideChange?
  let zoom: CanvasZoom?
  let onPointer: ((PointerInput) -> Void)?
  let onTextEdit: ((TextEditOutcome) -> Void)?
  let editing: (any CanvasEditing)?
  let onCancelLink: (() -> Void)?
  let coveredBottom: CGFloat
  let pictures: [ItemIdentifier: FigurePicture]
  let flags: [AgentFlag]
  let grid: CanvasGrid?

  public var body: some View {
    SceneCanvasRepresentable(
      scene: scene,
      outsideChange: outsideChange,
      zoom: zoom,
      onPointer: onPointer,
      onTextEdit: onTextEdit,
      editing: editing,
      onCancelLink: onCancelLink,
      coveredBottom: coveredBottom,
      pictures: pictures,
      flags: flags,
      grid: grid,
    )
  }

  /// Creates a canvas showing the scene. Give it the change from outside that made the scene,
  /// if any, in the same update: the canvas plays each change once, from the scene it drew
  /// before, and one landing while another plays waits for it; with none, or a change it has
  /// played already, the scene is the person's own and shows at once. Give it a zoom to show or
  /// change the zoom from outside the canvas, as a zoom control does, and a pointer handler to be
  /// told every press, drag and release
  /// of the left button, in the scene's units, and a text edit handler to be told every change of a
  /// text being edited in place and how each edit ended, and the window's diagram, to answer the
  /// Edit menu's Undo, Redo, Delete and Select All and the delete keys while the canvas has the
  /// keyboard focus. Give it a cancel handler only while an arrow is armed from outside the canvas:
  /// the canvas then tells the pointer handler every move of the pointer with no button held, and
  /// Escape calls the cancel handler; with none, it sends no such moves and passes Escape on. Give
  /// it how high a strip along its bottom the window's floating controls cover, in points, and a
  /// reveal keeps what it shows clear of it. Give it each figure's picture by the figure's id; a
  /// figure with none is drawn pending. Give it the flags of the agents working on the diagram:
  /// each is drawn round the items of its scene, over everything, and takes no clicks. Give it a
  /// grid to show its dots behind the scene, in the drawing and in the room past it alike.
  public init(
    scene: DiagramScene,
    outsideChange: OutsideChange? = nil,
    zoom: CanvasZoom? = nil,
    onPointer: ((PointerInput) -> Void)? = nil,
    onTextEdit: ((TextEditOutcome) -> Void)? = nil,
    editing: (any CanvasEditing)? = nil,
    onCancelLink: (() -> Void)? = nil,
    coveredBottom: CGFloat = 0,
    pictures: [ItemIdentifier: FigurePicture] = [:],
    flags: [AgentFlag] = [],
    grid: CanvasGrid? = nil,
  ) {
    self.scene = scene
    self.outsideChange = outsideChange
    self.zoom = zoom
    self.onPointer = onPointer
    self.onTextEdit = onTextEdit
    self.editing = editing
    self.onCancelLink = onCancelLink
    self.coveredBottom = coveredBottom
    self.pictures = pictures
    self.flags = flags
    self.grid = grid
  }

  /// The size of the drawing: the scene's bounds with the margin all round.
  static func contentSize(of scene: DiagramScene) -> CGSize {
    CanvasArea.rect(around: scene).size
  }
}

#Preview("A shape, then empty") {
  VStack {
    if let id = try? ItemIdentifier(validating: "preview") {
      DiagramCanvas(scene: previewScene(id: id))
    }
    DiagramCanvas(scene: DiagramScene(shapes: [], connectors: [], notes: [], bounds: nil))
  }
}

private func previewScene(id: ItemIdentifier) -> DiagramScene {
  let blue = DiagramColor(red: 0.2, green: 0.4, blue: 0.9, opacity: 0.12)
  let shape = SceneShape(
    id: id,
    form: .rectangle,
    frame: Rect(x: 0, y: 0, width: 160, height: 60),
    cornerRadius: 12,
    fill: blue,
    outline: DiagramStroke(color: blue, width: 1, pattern: .solid),
    hasBase: true,
    icon: nil,
    texts: [],
    badge: nil,
  )
  return DiagramScene(shapes: [shape], connectors: [], notes: [], bounds: shape.frame)
}
