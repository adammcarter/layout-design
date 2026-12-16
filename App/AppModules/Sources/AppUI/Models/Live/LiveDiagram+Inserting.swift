import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CorePresets

/// Boxes, shapes, texts and notes added, and two boxes joined, from the Insert menu: each one
/// call through the store and one step, named Insert.
extension LiveDiagram {
  /// Whether something can be inserted: nothing is under way or being saved. With the window's
  /// file in no store an insert is still ignored, as a paste is.
  var canInsert: Bool {
    !isBusy && session.isAtRest
  }

  /// Whether Connect can be chosen: something can be inserted, and exactly two boxes are
  /// selected.
  var canConnect: Bool {
    canInsert && session.connection(on: baseScene, of: diagram) != nil
  }

  /// The id an item made here carries until the session gives it a readable one.
  static var standIn: ItemIdentifier? {
    try? ItemIdentifier(validating: "new")
  }

  /// Adds a shape of the preset, named as `InsertItem.startingTitle(for:)` says, around the
  /// middle of the visible area, or of the drawing when none is known
  /// (`CanvasSession.insertion(of:around:on:of:measurer:)`). Once saved it is one step, named
  /// Insert, it alone is selected and its title is edited at once. A refusal or a failed save
  /// changes nothing and records nothing. Ignored unless `canInsert`.
  func insert(
    _ preset: ShapePreset,
    visibleArea: Rect?,
  ) {
    guard canInsert, let standIn = Self.standIn else {
      return
    }

    let shape = preset.makeShape(
      id: standIn,
      title: InsertItem.startingTitle(for: preset),
      subtitle: "",
      detail: "",
      container: nil,
    )
    let scene = baseScene
    let insertion = session.insertion(
      of: shape,
      around: middle(of: visibleArea, on: scene),
      on: scene,
      of: diagram,
      measurer: measurer,
    )
    commitEditing(insertion)
  }

  /// Adds an empty note as `insert(_:visibleArea:)` adds a shape: pinned to the one box or
  /// arrow selected, if that is the selection (`CanvasSession.noteInsertion`), else free
  /// around the middle of the visible area. Once saved its text is edited at once.
  func insertNote(visibleArea: Rect?) {
    guard canInsert, let standIn = Self.standIn else {
      return
    }

    let scene = baseScene
    let insertion = session.noteInsertion(
      of: DiagramNote(id: standIn, text: "", pinnedTo: nil, position: nil),
      around: middle(of: visibleArea, on: scene),
      on: scene,
      of: diagram,
      measurer: measurer,
    )
    commitEditing(insertion)
  }

  /// Joins the two selected boxes with a plain arrow (`CanvasSession.connection(on:of:)`); once
  /// saved it is one step, named Insert, and the new arrow alone is selected. Ignored unless
  /// `canConnect`.
  func connectSelection() {
    guard canInsert, let insertion = session.connection(on: baseScene, of: diagram) else {
      return
    }

    commit(insertion.edits, as: .insert) { [weak self] in
      self?.selectAdded(insertion.edits)
    }
  }

  /// Saves the insertion, if any, as one step named Insert, then edits the new item's text.
  private func commitEditing(_ insertion: Insertion?) {
    guard let insertion else {
      return
    }

    commit(insertion.edits, as: .insert) { [weak self] in
      self?.beginTextEdit(of: insertion.item)
    }
  }

  /// The middle of the visible area, else of the drawing, else the origin.
  private func middle(
    of visibleArea: Rect?,
    on scene: DiagramScene,
  ) -> Point {
    visibleArea?.center ?? scene.bounds?.center ?? .zero
  }
}
