import CoreBehaviour
import CoreDiagram
import CorePresets

/// The selection bar's view of the window's diagram: what it offers for the selection, and what
/// its controls do. A new kind or status is one call through the store and one step, named
/// Change Kind or Change Status; a refusal or a failed save changes nothing and records nothing.
extension LiveDiagram {
  /// What the selection bar offers for the selection (`SelectionBarControls`): none, so no
  /// bar, with nothing selected, while a text is edited in place, or while an arrow is armed
  /// from the bar.
  var barControls: SelectionBarControls? {
    guard !session.isEditingText, !session.isLinkArmed else {
      return nil
    }

    return SelectionBarControls(selection: session.selection, in: diagram)
  }

  /// Whether the selection bar's controls can be used now: nothing is under way or being saved.
  /// While a drag, a resize or a save is under way the bar stays, dimmed.
  var isBarEnabled: Bool {
    !isBusy && session.isAtRest
  }

  /// Makes the one selected box the kind or shape: the preset's form, corner radius, icon, fill,
  /// outline and name, everything else kept, its title too. Ignored for the kind it already is,
  /// and unless the bar offers that kind and can be used.
  func changeKind(to kind: ShapePreset) {
    guard
      isBarEnabled,
      barControls?.offers(.kind(kind)) == true,
      let shape = selectedShapes.first,
      ShapePreset(describing: shape) != kind
    else {
      return
    }

    var changed = shape
    kind.apply(to: &changed)
    commitChanges(shapes: [changed], connectors: [], as: .changeKind)
  }

  /// Gives every selected shape and arrow the status's badge, or takes any badge away for none,
  /// in one step; notes are left alone and every outline stays as saved. Ignored when nothing
  /// would change, and unless the bar offers a status and can be used.
  func changeStatus(to status: BadgePreset?) {
    guard isBarEnabled, barControls?.offers(.status(status)) == true else {
      return
    }

    let shapes = selectedShapes.map { shape in
      var changed = shape
      if let status {
        status.apply(to: &changed)
      } else {
        BadgePreset.clear(from: &changed)
      }
      return changed
    }
    let connectors = selectedConnectors.map { line in
      var changed = line
      if let status {
        status.apply(to: &changed)
      } else {
        BadgePreset.clear(from: &changed)
      }
      return changed
    }
    commitChanges(shapes: shapes, connectors: connectors, as: .changeStatus)
  }

  /// Arms an arrow from the one selected shape (`CanvasSession.armLink(slop:on:)`), at the slop
  /// a press is given at the canvas's zoom. Ignored unless the bar offers Connect and can be
  /// used.
  func armLink(slop: Double) {
    guard isBarEnabled, barControls?.offers(.connect) == true else {
      return
    }

    session.armLink(slop: slop, on: baseScene)
  }

  /// Calls the armed arrow off with nothing saved; the box stays selected.
  func cancelLink() {
    session.disarmLink()
  }

  /// What the Edit menu calls a step of the selection bar, Change Kind or Change Status, or of
  /// the Arrange menu.
  nonisolated static func otherWords(for name: CanvasHistory.StepName) -> String {
    switch name {
    case .changeKind:
      "Change Kind"
    case .changeStatus:
      "Change Status"
    default:
      arrangeWords(for: name)
    }
  }

  /// The selected shapes, in the diagram's order.
  private var selectedShapes: [DiagramShape] {
    diagram.shapes.filter { shape in
      session.selection.contains(shape.id)
    }
  }

  /// The selected connectors, in the diagram's order.
  private var selectedConnectors: [DiagramConnector] {
    diagram.connectors.filter { connector in
      session.selection.contains(connector.id)
    }
  }

  /// Saves the shapes and connectors as changed, with the pins, as one step with the name.
  private func commitChanges(
    shapes: [DiagramShape],
    connectors: [DiagramConnector],
    as name: CanvasHistory.StepName,
  ) {
    let edits = session.changes(shapes: shapes, connectors: connectors, on: baseScene, of: diagram)
    guard !edits.isEmpty else {
      return
    }

    commit(edits, as: name)
  }
}
