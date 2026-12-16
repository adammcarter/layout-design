import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram

/// A change from outside plays on one clock, in seconds, as one transition: what it removed
/// leaves, painted from the scene before, what it altered cross-fades in place, and what it added
/// arrives, all from its start (`CanvasMotion`); one too large for that is redrawn
/// (`CanvasScrollView+Redrawing`). The motion is held at its start, what leaves whole and what
/// arrives undrawn, while the view's adjustment glides, then plays; with Reduce Motion the view
/// is placed at once and the motion is made reduced, fading only. Its clock starts once that
/// start has been
/// drawn, so the work of showing the new scene and painting it never eats into its first beat, and
/// a display link of the canvas plays it (`MotionLink`). Wherever nobody can see the canvas no
/// frame comes, so a motion waiting or playing there ends at once.
extension CanvasScrollView {
  /// Holds the motion at its start: the items leaving, painted from the scene before with the
  /// pictures its cards were last drawn with, whole, the items altered drawn as the scene before
  /// drew them, with those pictures, and the items arriving not drawn. Nothing is held when
  /// nothing moves.
  func holdBack(
    _ motion: CanvasMotion,
    leavingFrom before: DiagramScene,
    pictures: [ItemIdentifier: FigurePicture],
  ) {
    guard motion.duration > 0 else {
      return
    }

    arrival = CanvasArrival(motion: motion)
    if motion.isRedraw {
      holdRedraw(from: before, pictures: pictures)
      return
    }

    drawing.leaving.hold(before, pictures: pictures, over: drawing.scene)
    let start = motion.looks(at: 0)
    if !start.changing.isEmpty || !start.rings.isEmpty {
      drawing.changing = ChangingLooks(before: before, pictures: pictures)
    }
    show(start)
  }

  /// Whether the canvas is drawn where someone can see it: in a window that is seen, and not
  /// hidden itself.
  var isSeen: Bool {
    guard let window else {
      return false
    }

    return isWindowSeen(window) && !isHiddenOrHasHiddenAncestor
  }

  /// The motion held plays once its start has been drawn, where someone can see it, with Reduce
  /// Motion too; else it ends at once. The drawing is asked to draw that start afresh, so a
  /// drawing comes even when nothing else has changed since the last one.
  func arrive() {
    guard var arrival else {
      return
    }
    guard isSeen, !arrival.motion.isRedraw || startRedraw() else {
      motionEnded()
      return
    }

    arrival.phase = .awaitingFirstDraw
    self.arrival = arrival
    motionSeconds = 0
    // Last, for a drawing may draw at once.
    drawing.needsDisplay = true
  }

  /// The drawing has drawn: a motion waiting for its start to be drawn starts its clock now,
  /// once. Any later drawing finds it playing and changes nothing.
  func drawingDrew() {
    guard var arrival, arrival.phase == .awaitingFirstDraw else {
      return
    }

    arrival.phase = .playing
    self.arrival = arrival
    arrivalsBegun += 1
    play(arrivalNumber: arrivalsBegun, lasting: arrival.motion.duration)
  }

  /// Watches whether the window the canvas moves to is seen.
  override func viewWillMove(toWindow newWindow: NSWindow?) {
    super.viewWillMove(toWindow: newWindow)
    let center = NotificationCenter.default
    let name = NSWindow.didChangeOcclusionStateNotification
    if let window {
      center.removeObserver(self, name: name, object: window)
    }
    if let newWindow {
      center.addObserver(
        self,
        selector: #selector(windowSeenChanged),
        name: name,
        object: newWindow,
      )
    }
  }

  /// The window has been shown, hidden or covered.
  @objc
  private func windowSeenChanged(_: Notification) {
    endMotionNobodySees()
  }

  /// The canvas, or a view holding it, has been hidden.
  override func viewDidHide() {
    super.viewDidHide()
    endMotionNobodySees()
  }

  /// A motion waiting for its start to be drawn, or playing, where nobody now sees the canvas
  /// ends at once, and the change waiting behind it plays: no drawing and no frame may come.
  func endMotionNobodySees() {
    let phase = arrival?.phase
    guard phase == .awaitingFirstDraw || phase == .playing, !isSeen else {
      return
    }

    motionEnded()
  }

  /// The glide the items were held back for has ended, been stopped or been replaced.
  func glideLeft() {
    if arrival?.phase == .awaitingGlide {
      arrive()
    }
  }

  /// Shows every item of the scene in full and nothing that leaves, ending any motion under way;
  /// the end it may still report is then an old one's.
  func finishArriving() {
    guard arrival != nil else {
      return
    }

    arrival = nil
    arrivalsBegun += 1
    motionLink?.stop()
    motionLink = nil
    drawing.looks = [:]
    drawing.changing = nil
    drawing.leaving.letGo()
    letGoOfRedraw()
  }

  /// Draws the motion as far along as it is.
  func showArrival() {
    guard let arrival, arrival.phase == .playing else {
      return
    }

    let seconds = Double(motionSeconds)
    if let progress = arrival.motion.redrawProgress(at: seconds) {
      drawing.redraw.progress = progress
      return
    }

    show(arrival.motion.looks(at: seconds))
  }

  /// Paints the arriving items, the leaving ones and the altered ones at their looks, with the
  /// rings.
  private func show(_ looks: MotionLooks) {
    drawing.looks = looks.arriving
    drawing.leaving.looks = looks.leaving
    drawing.changing?.progress = looks.changing
    drawing.changing?.rings = looks.rings
  }

  /// Plays a motion by the arrival player when one is set, handing it the seconds, else by a
  /// display link of the canvas; the easing is in the motion's own sums. Its end is reported
  /// under its number.
  private func play(
    arrivalNumber number: Int,
    lasting duration: Double,
  ) {
    let end: @MainActor () -> Void = { [weak self] in
      self?.arrivalEnded(number)
    }
    guard let arrivalPlayer else {
      motionLink = MotionLink(
        view: self,
        lasting: duration,
        moveTo: { [weak self] seconds in
          self?.motionSeconds = seconds
        },
        end: end,
      )
      return
    }

    arrivalPlayer(
      { [weak self] seconds in
        self?.motionSeconds = seconds
      },
      end,
    )
  }

  /// The newest motion has ended: every item shows in full, and the change waiting, if any,
  /// plays.
  private func arrivalEnded(_ number: Int) {
    guard number == arrivalsBegun else {
      return
    }

    motionEnded()
  }
}
