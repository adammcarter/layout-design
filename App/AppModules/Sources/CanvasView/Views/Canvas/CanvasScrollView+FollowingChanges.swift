import CoreDiagram
import CoreGeometry

/// With the zoom following changes (`CanvasZoom.followsChanges`), a change from outside that is
/// not redrawn, and whose added or altered items are not all wholly in view, moves the view at the
/// zoom it has, as the view's adjustment for the change. Changes landing close together count as
/// one burst (`FollowedBurst`): when all the burst follows fits the room clear of the bars, the
/// view pans by the least that shows it all (`CanvasReveal(showingTogether:)`); else by the least
/// that shows the newest change's items whole (`CanvasReveal(showingWhole:)`). What it shows this
/// way is never counted by the changes chip, for the change's own ring plays there.
extension CanvasScrollView {
  /// Where to go to show what the change added or altered, with what the rest of its burst did
  /// when all of it fits, worked out from the view the canvas shows now; none when the zoom does
  /// not follow changes, the change is redrawn, the scene holds none of its items, or they are all
  /// wholly in view. The change joins the burst whenever the zoom follows and it is not redrawn.
  func followReveal(
    of change: OutsideChange,
    isRedraw: Bool,
  ) -> CanvasReveal? {
    guard zoom?.followsChanges == true, !isRedraw else {
      return nil
    }

    followedBurst.land(change.followed, at: now())
    let frames = followedFrames(of: change.followed)
    guard
      !frames.isEmpty,
      let alone = CanvasReveal(
        showingWhole: Array(frames.values),
        from: clearArea,
        at: magnification,
      )
    else {
      return nil
    }

    let burst = followedFrames(of: followedBurst.items)
    return CanvasReveal(
      showingTogether: Array(burst.values),
      from: clearArea,
      at: magnification,
    ) ?? alone
  }

  /// The items of the change the view shows once it has moved as the reveal says, or stays: those
  /// it follows with any part in that area. None when the reveal is none and the zoom does not
  /// follow changes.
  func followShown(
    of change: OutsideChange,
    by reveal: CanvasReveal?,
  ) -> Set<ItemIdentifier> {
    guard zoom?.followsChanges == true else {
      return []
    }

    let area = reveal?.area ?? clearArea
    return Set(followedFrames(of: change.followed).filter { _, frame in
      frame.intersects(area)
    }
    .keys)
  }

  /// The frame of each of the items, as the scene drawn now holds it.
  private func followedFrames(of items: Set<ItemIdentifier>) -> [ItemIdentifier: Rect] {
    Self.frames(in: scene).filter { item, _ in
      items.contains(item)
    }
  }
}
