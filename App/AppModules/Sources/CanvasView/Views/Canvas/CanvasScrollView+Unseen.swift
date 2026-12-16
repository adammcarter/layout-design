import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry

/// The items a change from outside changed the content of while none of their parts was in view
/// clear of the floating bars (`UnseenChanges`): counted as a change lands, let go of as the view
/// moves or the room changes size, as a scene of the person's own removes or changes them, and
/// all at once when the person asks to be shown them. The zoom is told the count.
extension CanvasScrollView {
  /// Counts the items, by the frames the scene drawn now gives them, none of whose parts is in
  /// view, each with the owner of its change, if any.
  func countUnseen(
    _ items: Set<ItemIdentifier>,
    owners: [ItemIdentifier: ChangeOwner],
  ) {
    guard !items.isEmpty else {
      return
    }

    let frames = Self.frames(in: scene).filter { item, _ in
      items.contains(item)
    }
    unseen.land(frames, in: clearArea, owners: owners)
    unseenChanged(isRingBegun: false)
  }

  /// Lets go of each item counted that is now in part in view, or that the scene no longer holds,
  /// and begins the ring of each item waiting for one now in view, once no glide is under way.
  func lookAtUnseen() {
    guard !unseen.isEmpty || unseen.hasRings else {
      return
    }

    let isRingBegun = unseen.look(
      at: clearArea,
      frames: Self.frames(in: scene),
      startingRings: !isGliding,
    )
    unseenChanged(isRingBegun: isRingBegun)
  }

  /// Lets go of each item counted or ringing that a scene of the person's own draws
  /// differently from the scene before, selection and handles aside.
  func ownSceneShown(after before: DiagramScene) {
    guard !unseen.isEmpty || unseen.hasRings else {
      return
    }

    let after = scene
    let edited = unseen.marked.filter { item in
      Self.isDrawnDifferently(item, before: before, after: after)
    }
    unseen.edited(edited)
    let isRingBegun = unseen.look(
      at: clearArea,
      frames: Self.frames(in: after),
      startingRings: !isGliding,
    )
    unseenChanged(isRingBegun: isRingBegun)
  }

  /// Tells the zoom how many items are counted.
  func tellUnseen() {
    zoom?.followUnseen(unseen.count)
  }

  /// The frame of every shape, note and figure of the scene, by its identifier.
  static func frames(in scene: DiagramScene) -> [ItemIdentifier: Rect] {
    var frames: [ItemIdentifier: Rect] = [:]
    for shape in scene.shapes {
      frames[shape.id] = shape.frame
    }
    for note in scene.notes {
      frames[note.id] = note.frame
    }
    for figure in scene.figures {
      frames[figure.id] = figure.frame
    }
    return frames
  }

  /// Whether the scene after draws the item differently from the scene before, or not at all,
  /// selection and handles aside.
  private static func isDrawnDifferently(
    _ item: ItemIdentifier,
    before: DiagramScene,
    after: DiagramScene,
  ) -> Bool {
    if let old = before.shapes.first(where: { $0.id == item }) {
      return after.shapes.first { $0.id == item }.map { new in
        drawn(old) != drawn(new)
      } ?? true
    }
    if let old = before.notes.first(where: { $0.id == item }) {
      return after.notes.first { $0.id == item }.map { new in
        drawn(old) != drawn(new)
      } ?? true
    }
    if let old = before.figures.first(where: { $0.id == item }) {
      return after.figures.first { $0.id == item }.map { new in
        drawn(old) != drawn(new)
      } ?? true
    }
    return true
  }

  private static func drawn(_ shape: SceneShape) -> SceneShape {
    var shape = shape
    shape.isSelected = false
    shape.isResizable = true
    return shape
  }

  private static func drawn(_ note: SceneNote) -> SceneNote {
    var note = note
    note.isSelected = false
    return note
  }

  private static func drawn(_ figure: SceneFigure) -> SceneFigure {
    var figure = figure
    figure.isSelected = false
    return figure
  }
}
