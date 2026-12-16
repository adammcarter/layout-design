import CanvasRender
import CanvasView
import CoreBehaviour
import CoreDiagram
import SwiftUI

/// One document window's content: the canvas edge to edge, running under the Mac's own title
/// bar and toolbar, with the zoom pill floating over its bottom-left corner, the changes chip at
/// its top middle while changes from outside wait out of view and, given the window's diagram,
/// the selection bar in the bottom middle while something is selected. The
/// canvas pans and zooms by itself, tells the pointer handler what the left button does, tells
/// the text edit handler how each edit of a text in place ended, and answers the system's Edit
/// menu from the window's diagram, if any, while it has the keyboard focus.
struct DiagramViewerContent: View {
  let scene: DiagramScene
  let editing: (any CanvasEditing)?

  /// The window's diagram, for the selection bar; none shows no bar.
  let live: LiveDiagram?

  /// Each figure's picture, by the figure's id, as the window's pictures hold them.
  let pictures: [ItemIdentifier: FigurePicture]

  /// The flags of the agents working on the window's diagram.
  let flags: [AgentFlag]

  /// The agent known to have made the newest change from outside of each item it touched.
  let changeOwners: [ItemIdentifier: ChangeOwner]

  /// The grid the canvas shows, if any.
  let grid: CanvasGrid?
  let onPointer: (PointerInput) -> Void
  let onTextEdit: (TextEditOutcome) -> Void

  /// This window's zoom, shared by the pill, the View menu and the window's toolbar. It is
  /// never saved.
  @State
  private var zoom: CanvasZoom

  /// How high a strip along the bottom the floating bars cover, for the canvas's reveals.
  @State
  private var coveredBottom: CGFloat = 0

  /// The content for the scene. The zoom is the window's, or one of its own when none is given.
  /// The figures' pictures, the agents' flags and the owners of the newest change's items are
  /// handed to the canvas as given.
  init(
    scene: DiagramScene,
    editing: (any CanvasEditing)?,
    live: LiveDiagram? = nil,
    zoom: CanvasZoom = CanvasZoom(),
    pictures: [ItemIdentifier: FigurePicture] = [:],
    flags: [AgentFlag] = [],
    changeOwners: [ItemIdentifier: ChangeOwner] = [:],
    grid: CanvasGrid? = nil,
    onPointer: @escaping (PointerInput) -> Void,
    onTextEdit: @escaping (TextEditOutcome) -> Void,
  ) {
    self.scene = scene
    self.editing = editing
    self.live = live
    self.pictures = pictures
    self.flags = flags
    self.changeOwners = changeOwners
    self.grid = grid
    _zoom = State(initialValue: zoom)
    self.onPointer = onPointer
    self.onTextEdit = onTextEdit
  }

  var body: some View {
    DiagramCanvas(
      scene: scene,
      outsideChange: live?.outsideChange?.owned(by: changeOwners),
      zoom: zoom,
      onPointer: onPointer,
      onTextEdit: onTextEdit,
      editing: editing,
      onCancelLink: cancelLink,
      coveredBottom: coveredBottom,
      pictures: pictures,
      flags: flags,
      grid: grid,
    )
    .ignoresSafeArea()
    .overlay {
      BottomBars(zoom: zoom, selection: scene.selectionBounds, live: live) { height in
        coveredBottom = height
      }
    }
    .overlay(alignment: .top) {
      ChangesChip(zoom: zoom)
        .padding(.top, 12)
    }
    .focusedSceneValue(zoom)
  }

  /// Calls off the arrow armed from the selection bar, while one is; none otherwise, so the
  /// canvas follows the pointer and takes Escape only then.
  private var cancelLink: (() -> Void)? {
    guard let live, live.session.isLinkArmed else {
      return nil
    }

    return {
      live.cancelLink()
    }
  }
}

#Preview("Empty diagram") {
  DiagramViewerContent(
    scene: DiagramScene(
      diagram: Diagram(title: "Empty", direction: .down),
      measurer: CoreTextMeasurer(),
    ),
    editing: nil,
  ) { _ in
    // Nothing to select.
  } onTextEdit: { _ in
    // Nothing to edit.
  }
}
