import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram

/// Every scene reaches the canvas here, with the change from outside that made it, if any. A
/// change plays from the scene the canvas draws: the view's adjustment glides first (to where
/// the following rule puts the new drawing, or to added items none of which is in view), then
/// the motion plays. One that lands while another plays waits until that one has played out,
/// folded with any that land after it; a scene of the person's own shows at once and lets go of
/// both.
extension CanvasScrollView {
  /// Shows the scene the window hands over. With a change from outside the canvas has not been
  /// handed before, the scene is that change's: it plays, or waits for the one playing. Any other
  /// scene is the person's own, as a click, an undo or an edit brings: it shows at once, every
  /// item in full, and nothing waits; the scene last handed over again changes nothing while a
  /// change plays.
  func show(
    _ newScene: DiagramScene,
    change: OutsideChange?,
  ) {
    if let change, change.number != seenChange {
      seenChange = change.number
      handedScene = newScene
      let landed = LandedChange(change: change, scene: newScene)
      let next = motions.land(landed) { older, newer in
        older.folding(newer)
      }
      if let next {
        play(next)
      }
      return
    }

    showOwn(newScene)
  }

  /// The change playing has played out to its end: every item shows in full, and the one
  /// waiting, if any, plays from what the canvas draws.
  func motionEnded() {
    finishArriving()
    if let next = motions.finish() {
      play(next)
    }
  }

  /// Shows a scene of the person's own, ending what plays and letting go of what waits.
  private func showOwn(_ newScene: DiagramScene) {
    let before = drawing.scene
    guard !motions.isEmpty else {
      handedScene = newScene
      showScene(newScene)
      ownSceneShown(after: before)
      return
    }
    guard newScene != handedScene else {
      return
    }

    // A glide that adjusts a following view for the change ends with it, at the rule's place.
    let isAdjusting = arrival?.phase == .awaitingGlide && following != .person
    handedScene = newScene
    motions.clear()
    finishArriving()
    showScene(newScene)
    ownSceneShown(after: before)
    if isAdjusting {
      follow()
    }
  }

  /// Plays a change from the scene the canvas draws to the change's own: shows the new scene,
  /// placed as the following rule asks, holds the motion at its start, with what the change
  /// removed painted from the scene drawn before and what it added not drawn, makes the view's
  /// adjustment from the picture as it was, and plays the motion once no glide is under way.
  /// With nothing to move it has played out at once, the new scene placed at once.
  private func play(_ landed: LandedChange) {
    let before = drawing.scene
    let pictures = drawing.lastPictures
    let shown = CanvasHold(
      shownFrom: contentView.bounds.origin,
      areaOrigin: CanvasArea.rect(around: before).origin,
    )
    let zoom = magnification
    showScene(landed.scene)
    let change = landed.change
    let motion = CanvasMotion(
      from: before,
      to: landed.scene,
      difference: change.difference,
      arriving: change.arriving,
      isReduced: prefersLessMotion(),
    )
    let follow = followReveal(of: change, isRedraw: motion.isRedraw)
    lookAtUnseen()
    for item in motion.ringed {
      changeOwners[item] = change.owners[item]
    }
    showRingOwners()
    countUnseen(
      motion.ringed.subtracting(followShown(of: change, by: follow)),
      owners: change.owners,
    )
    holdBack(motion, leavingFrom: before, pictures: pictures)
    guard arrival != nil else {
      motionEnded()
      return
    }

    adjust(
      from: shown,
      at: zoom,
      revealing: change.items,
      following: follow,
    )
    if isGliding {
      arrival?.phase = .awaitingGlide
    } else {
      arrive()
    }
  }
}
