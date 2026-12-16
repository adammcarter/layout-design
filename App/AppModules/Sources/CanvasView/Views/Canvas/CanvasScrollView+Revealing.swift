import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import SwiftUI

/// The view's adjustment for a change from outside that plays: one glide, with the motion held
/// at its start until it ends. In a view that follows the drawing as it opened, or whole after
/// Zoom to Fit, the change lands on the picture as it was and the view glides to where the
/// rule puts the new drawing; in any view, added items none of which is then in view are glided
/// to instead. Items the person asks to see, from a line of Recent Changes, are glided to at the
/// view's zoom unless wholly in view, and ring once in view (`UnseenChanges`).
extension CanvasScrollView {
  /// How the zoom's number rolls while the view's adjustment glides, as it does for a zoom a
  /// control asks for.
  static let revealRolling = Animation.snappy(duration: glideTime)

  /// Makes the view's adjustment for a change whose scene is shown, placed as the following rule
  /// asks. `shown` and `zoom` are where the canvas showed the scene before from and at.
  ///
  /// When the view follows and a glide can be seen, the canvas goes back to show the new scene so
  /// that every item in both scenes is where it was on screen, then glides to the rule's place.
  /// When none of the added items is in view at that place, it glides to them as
  /// `CanvasReveal` says, clear of the strip the floating bars cover, and the view is then the
  /// person's. A reveal for following changes, when there is one, goes before both. Nothing moves
  /// when none asks for a move.
  func adjust(
    from shown: CanvasHold,
    at zoom: CGFloat,
    revealing items: Set<ItemIdentifier>,
    following follow: CanvasReveal? = nil,
  ) {
    let reveal = follow ?? reveal(items)
    guard following != .person, glides, isSeen else {
      if let reveal {
        glide(to: reveal)
      }
      return
    }

    let placed = (zoom: magnification, origin: contentView.bounds.origin)
    showAsBefore(from: shown, at: zoom)
    if let reveal {
      glide(to: reveal)
      return
    }

    withAnimation(Self.revealRolling) {
      glide(
        toZoom: placed.zoom,
        showingFrom: placed.origin,
      )
    }
  }

  /// Where to glide to show the items when none of them is in view, worked out from the view the
  /// canvas shows now; none when one is, or the scene lacks one of them.
  private func reveal(
    _ items: Set<ItemIdentifier>,
    isChanged: Bool = false,
  ) -> CanvasReveal? {
    let shapes = scene.shapes.filter { shape in
      items.contains(shape.id)
    }
    let notes = scene.notes.filter { note in
      items.contains(note.id)
    }
    let figures = scene.figures.filter { figure in
      items.contains(figure.id)
    }
    let frames = shapes.map(\.frame) + notes.map(\.frame) + figures.map(\.frame)
    guard !items.isEmpty, frames.count == items.count else {
      return nil
    }

    if isChanged {
      return CanvasReveal(showingChanged: frames, from: clearArea, at: magnification)
    }
    return CanvasReveal(showing: frames, from: clearArea, at: magnification)
  }

  /// Glides to show the items changed out of view, zooming out only as far as shows them, and
  /// counts none of them again; each rings once the glide has brought it into view.
  func showUnseen() {
    let items = unseen.items
    unseen.clear()
    tellUnseen()
    if let reveal = reveal(items, isChanged: true) {
      glide(to: reveal)
    }
  }

  /// Shows the shapes, notes and Mermaid cards of the scene among the items, and rings each.
  func show(_ items: Set<ItemIdentifier>) {
    var frames: [ItemIdentifier: Rect] = [:]
    for shape in scene.shapes where items.contains(shape.id) {
      frames[shape.id] = shape.frame
    }
    for note in scene.notes where items.contains(note.id) {
      frames[note.id] = note.frame
    }
    for figure in scene.figures where items.contains(figure.id) {
      frames[figure.id] = figure.frame
    }
    guard !frames.isEmpty else {
      return
    }

    unseen.ring(Set(frames.keys), owners: changeOwners)
    if let reveal = CanvasReveal(
      showingWhole: Array(frames.values),
      from: clearArea,
      at: magnification,
    ) {
      glide(to: reveal)
    }
    lookAtUnseen()
  }

  /// Glides as the reveal says, with the zoom's number rolling; the view is then the person's.
  private func glide(to reveal: CanvasReveal) {
    following = .person
    hold = nil
    withAnimation(Self.revealRolling) {
      glide(
        toShow: CanvasArea.viewRect(of: reveal.area, in: scene),
        upTo: reveal.zoom,
        centring: true,
      )
    }
  }

  /// Shows the scene the canvas draws at the zoom, from where the canvas showed the scene before
  /// from, moved by as far as the drawing's area has moved, so every point of the scene is where
  /// it was on screen.
  private func showAsBefore(
    from shown: CanvasHold,
    at zoom: CGFloat,
  ) {
    let area = CanvasArea.rect(around: scene)
    let size = contentView.frame.size
    let asBefore = CGRect(
      x: shown.shownFrom.x + shown.areaOrigin.x - area.minX,
      y: shown.shownFrom.y + shown.areaOrigin.y - area.minY,
      width: size.width / zoom,
      height: size.height / zoom,
    )
    place(
      at: zoom,
      from: contentView.constrainBoundsRect(asBefore).origin,
    )
  }
}
