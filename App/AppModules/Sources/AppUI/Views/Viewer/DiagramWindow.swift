import CanvasRender
import CanvasView
import CoreDiagram
import MermaidRender
import SwiftUI

/// One document window: it shows its system document's diagram and commits every change to
/// it, each one a step on the document's undo manager. A new document object, as the system
/// hands over when it reads the file again, reverts it or restores a version, comes with the same
/// undo manager: the window keeps its undo list, with the change from outside as one more step,
/// and its zoom and place, unless the change added items the person cannot see, which it
/// glides into view. Its diagram answers the system's Edit menu through the canvas while the
/// canvas has the keyboard focus, and the Insert menu while the window is in front. Its toolbar
/// adds boxes, shapes, texts, notes and arrows, and undoes and redoes, as those menus do. Its
/// figures' pictures come from the app's Mermaid renderer, drawn for the window's appearance; a
/// picture arriving changes nothing in the document. Its toolbar shows the agents connected to
/// its file, from the app's list in the environment. Its canvas shows the dotted grid while the
/// app's grid setting in the environment says so, and a drag snaps as the app's settings it is
/// given say when the drag begins.
struct DiagramWindow: View {
  let document: DiagramDocument

  /// Whether the system lets this window change its document.
  let isEditable: Bool

  /// The document's file; none until it is first saved.
  let fileURL: URL?

  @Environment(\.undoManager)
  private var undoManager

  @Environment(\.colorScheme)
  private var colorScheme

  @Environment(\.mermaidRendering)
  private var renderer

  @Environment(\.connectedAgents)
  private var agents

  @Environment(\.canvasPreferences)
  private var canvasPreferences

  @State
  private var live: LiveDiagram

  /// This window's zoom, shared by the canvas, the pill, the View menu and the toolbar.
  @State
  private var zoom = CanvasZoom()

  /// Whether this window's "Add a Box" popover is showing.
  @State
  private var addBox = AddBoxPopover()

  /// This window's figures' pictures, made with the environment's renderer when the window first
  /// shows its diagram, unless given.
  @State
  private var pictures: FigurePictures?

  /// A window for the document. Its pictures are drawn by the given model, else by one of its own
  /// that asks the environment's renderer. Its drags snap as the given settings say, else to
  /// other boxes only.
  init(
    document: DiagramDocument,
    isEditable: Bool,
    fileURL: URL? = nil,
    pictures: FigurePictures? = nil,
    preferences: CanvasPreferences? = nil,
  ) {
    self.document = document
    self.isEditable = isEditable
    self.fileURL = fileURL
    _live = State(initialValue: LiveDiagram(diagram: document.diagram, preferences: preferences))
    _pictures = State(initialValue: pictures)
  }

  var body: some View {
    DiagramViewerContent(
      scene: live.scene,
      editing: live,
      live: live,
      zoom: zoom,
      pictures: pictures?.pictures ?? [:],
      flags: agents?.flags(forFile: fileURL, in: live.diagram) ?? [],
      changeOwners: changeOwners,
      grid: canvasPreferences?.grid,
    ) { input in
      live.pointer(input)
    } onTextEdit: { outcome in
      live.textEdit(outcome)
    }
    .toolbar {
      DiagramToolbar(
        live: live,
        zoom: zoom,
        addBox: addBox,
        agents: agents,
        fileURL: fileURL,
      )
    }
    .focusedSceneValue(live)
    .focusedSceneValue(addBox)
    .pictureExporting(live: live, pictures: pictures?.pictures ?? [:], fileURL: fileURL)
    .onChange(of: loading, initial: true) {
      live.load(document, undoManager: undoManager, isEditable: isEditable)
    }
    .onChange(of: drawing, initial: true) {
      let model = pictures ?? FigurePictures(renderer: renderer)
      pictures = model
      model.show(live.diagram.figures, appearance: MermaidAppearance(colorScheme))
    }
  }

  /// The agent known to have made the change of each item the window's newest change from
  /// outside touched, as that change lands.
  private var changeOwners: [ItemIdentifier: ChangeOwner] {
    guard let change = live.outsideChange, let agents else {
      return [:]
    }

    return agents.owners(of: change.touched, forFile: fileURL, in: live.diagram)
  }

  /// What the window's pictures are drawn from: its diagram's figures and its appearance.
  private var drawing: [AnyHashable] {
    [live.diagram.figures, MermaidAppearance(colorScheme)]
  }

  /// What the window's diagram is loaded from: the document object, the undo manager and
  /// whether the window may change the document.
  private var loading: [AnyHashable] {
    [
      ObjectIdentifier(document),
      undoManager.map(ObjectIdentifier.init),
      isEditable,
    ]
  }
}

#Preview("New diagram") {
  DiagramWindow(document: DiagramDocument(), isEditable: true)
}
