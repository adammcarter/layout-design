import AppKit
import CanvasRender

/// The agents' flags move on one clock in seconds, by a display link of the canvas
/// (`MotionLink`), only while one moves or fades; a flag at rest costs no frames. Each new
/// target plays on from where the flags are drawn, in place of the run under way. Wherever nobody
/// can see the canvas no frame comes, so the flags come to rest at once.
extension CanvasScrollView {
  /// What moves the flags: the player, the display link, the count of runs begun and the
  /// seconds the newest has run.
  struct FlagPlaying {
    /// Plays the flags in the display link's place, when set, as a test does: moved along in
    /// seconds from when the newest run began.
    var player: GlidePlayer?

    /// The display link moving the flags, when no player is set, while one moves.
    var link: MotionLink?

    /// How many runs have begun, which tells a replaced run's end from the newest's.
    var runsBegun = 0

    /// How far along the newest run is, in seconds.
    var seconds: CGFloat = 0
  }

  /// Has the drawing tell the canvas each time it has drawn, of new targets for its flags and of
  /// a new scene moving the area's origin, and move the flags as the person asks the Mac for
  /// motion.
  func watchDrawing() {
    drawing.drawn = { [weak self] in
      self?.drawingDrew()
    }
    drawing.reducesFlagMotion = { [weak self] in
      self?.prefersLessMotion() ?? false
    }
    drawing.flagsRetargeted = { [weak self] in
      self?.playFlags()
    }
    drawing.areaMoved = { [weak self] in
      self?.markBackdrop()
    }
  }

  /// Plays the flags from where they are drawn for as long as the longest has left to move: by
  /// the player when one is set, else by a display link where someone can see the canvas; where
  /// nobody does, they come to rest at once. Nothing plays when every flag is at rest.
  func playFlags() {
    flagPlaying.runsBegun += 1
    let number = flagPlaying.runsBegun
    flagPlaying.link?.stop()
    flagPlaying.link = nil
    flagPlaying.seconds = 0
    guard drawing.flagMotion.isMoving else {
      return
    }

    let moveTo: @MainActor (CGFloat) -> Void = { [weak self] seconds in
      self?.moveFlags(to: seconds, run: number)
    }
    let end: @MainActor () -> Void = { [weak self] in
      self?.flagsEnded(number)
    }
    if let player = flagPlaying.player {
      player(moveTo, end)
      return
    }
    guard isSeen else {
      end()
      return
    }

    flagPlaying.link = MotionLink(
      view: self,
      lasting: drawing.flagMotion.remaining,
      moveTo: moveTo,
      end: end,
    )
  }

  /// Moves the newest run's flags on to the seconds from its start.
  private func moveFlags(
    to seconds: CGFloat,
    run number: Int,
  ) {
    guard number == flagPlaying.runsBegun else {
      return
    }

    drawing.passFlags(Double(seconds - flagPlaying.seconds))
    flagPlaying.seconds = seconds
  }

  /// The newest run has ended: every flag is at rest.
  private func flagsEnded(_ number: Int) {
    guard number == flagPlaying.runsBegun else {
      return
    }

    drawing.settleFlags()
    flagPlaying.link = nil
  }
}
