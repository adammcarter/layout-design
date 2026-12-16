import AppKit
import CanvasRender

/// The change ring round each item changed out of view (`UnseenChanges`), played once as the item
/// first comes into view, by any route: at the end of a glide that brings it, or as the person's
/// own scroll or zoom does. One clock in seconds plays the rings, from when the newest began, by a
/// display link of the canvas (`MotionLink`), with Reduce Motion too, for a ring only fades.
/// Wherever nobody can see the canvas no ring plays: each ends at once.
extension CanvasScrollView {
  /// The count or the rings have changed: the zoom is told the count, the drawing the rings, and
  /// a ring that began plays.
  func unseenChanged(isRingBegun: Bool) {
    tellUnseen()
    showRingOwners()
    drawing.unseenRings = unseen.rings
    if isRingBegun {
      playUnseenRings()
    }
  }

  /// Hands the drawing the owner of each item's change, as the newest change and the unseen
  /// count know them, for its ring's colour and name.
  func showRingOwners() {
    drawing.ringOwners = changeOwners.merging(unseen.owners) { _, unseen in
      unseen
    }
  }

  /// Plays the rings on from now, in place of any run under way, for as long as a ring begun now
  /// lasts: by the player when one is set, else by a display link of the canvas where someone
  /// can see it; where nobody sees it, the run ends at once.
  private func playUnseenRings() {
    unseenRunsBegun += 1
    let number = unseenRunsBegun
    unseenLink?.stop()
    unseenLink = nil
    unseenSeconds = 0
    let moveTo: @MainActor (CGFloat) -> Void = { [weak self] seconds in
      self?.moveUnseenRings(to: seconds, run: number)
    }
    let end: @MainActor () -> Void = { [weak self] in
      self?.unseenRingsEnded(number)
    }
    if let unseenPlayer {
      unseenPlayer(moveTo, end)
      return
    }
    guard isSeen else {
      end()
      return
    }

    unseenLink = MotionLink(view: self, lasting: CanvasMotion.ringTime, moveTo: moveTo, end: end)
  }

  /// Moves the newest run's rings on to the seconds from its start.
  private func moveUnseenRings(
    to seconds: CGFloat,
    run number: Int,
  ) {
    guard number == unseenRunsBegun else {
      return
    }

    unseen.pass(Double(seconds - unseenSeconds))
    unseenSeconds = seconds
    drawing.unseenRings = unseen.rings
  }

  /// The newest run has ended: every ring begun with it has played out.
  private func unseenRingsEnded(_ number: Int) {
    guard number == unseenRunsBegun else {
      return
    }

    moveUnseenRings(to: CGFloat(CanvasMotion.ringTime), run: number)
    unseenLink = nil
  }
}
