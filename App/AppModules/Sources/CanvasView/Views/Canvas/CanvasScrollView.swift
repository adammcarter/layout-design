import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry

/// The system's scrolling view around the drawing: two fingers pan and a pinch zooms, both
/// the system's own. The room can travel past the drawing on every side, whether or not it
/// fits, until only a strip of it is left in the room (`RoamingClipView`), and it stops dead
/// there and stays where it is left. It opens at actual size: in the middle of the room on
/// an axis the drawing fits, else from the drawing's left or top edge. Until the person first
/// pans or zooms it shows the drawing so again whenever the room or the drawing changes size.
/// A zoom a control asks for glides there, so the person sees where the drawing went.
final class CanvasScrollView: NSScrollView {
  /// The smallest and the largest zoom a person can reach.
  static let zoomRange: ClosedRange<CGFloat> = ZoomSteps.smallest ... ZoomSteps.largest

  /// The canvas colour for whichever appearance it is drawn in.
  static let canvasBackground = NSColor(name: nil) { appearance in
    let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
    let color = ScenePainter(appearance: isDark ? .dark : .light).canvasColor
    return NSColor(cgColor: color) ?? .windowBackgroundColor
  }

  /// How long a zoom a control asks for takes to glide to its new amount.
  static let glideTime: TimeInterval = 0.3

  let drawing: SceneDrawingView

  /// The canvas colour and the grid's dots behind the clip view, while there is a grid
  /// (`GridBackdropView`); not among the scroll view's subviews while there is none.
  let backdrop: GridBackdropView

  /// The grid shown behind the scene, in the drawing and in the room past it; none shows none,
  /// and the scroll view then draws its own background, as it always has.
  var grid: CanvasGrid? {
    didSet {
      if grid != oldValue {
        drawing.grid = grid
        fitBackdrop()
      }
    }
  }

  /// Told every press, drag and release of the left button, in the scene's units: over the
  /// drawing and over the room past it alike.
  var onPointer: ((PointerInput) -> Void)?

  /// The system's text view over the text of an item being edited in place.
  let textEditing = CanvasTextEditing()

  /// The window's diagram, asked to answer the Edit menu's Undo, Redo, Delete and Select All,
  /// and the delete keys, while the canvas has the keyboard focus.
  var editing: (any CanvasEditing)?

  /// Called when Escape is pressed while an arrow is armed from outside the canvas. Set only
  /// while one is: then every move of the pointer with no button held is told to the pointer
  /// handler too.
  var onCancelLink: (() -> Void)? {
    didSet {
      followPointerWhileArmed()
    }
  }

  /// The area that has the window send the pointer's moves to the canvas while an arrow is
  /// armed; none otherwise.
  var armedTracking: NSTrackingArea?

  /// The zoom control's model, told the zoom whenever it changes, whatever changed it.
  weak var zoom: CanvasZoom?

  /// Whether the person has asked the Mac for less motion. A zoom a control asks for then
  /// happens at once.
  var prefersLessMotion: () -> Bool = {
    NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
  }

  /// The time now, which a test sets by hand.
  var now: () -> ContinuousClock.Instant = {
    .now
  }

  /// Whether a window is drawn where someone can see it: shown, not in the Dock and not wholly
  /// covered. A motion waits for its start to be drawn only in such a window; in any other no
  /// picture may come, so it ends at once.
  var isWindowSeen: (NSWindow) -> Bool = { window in
    window.isVisible && !window.isMiniaturized && window.occlusionState.contains(.visible)
  }

  /// How the canvas shows the drawing as the room or the drawing changes size.
  enum Following {
    /// As it opened: at actual size, in the middle or from the drawing's start.
    case opening
    /// The whole drawing, never above actual size, as Zoom to Fit shows it.
    case whole
    /// Where the person left it, once they have panned or zoomed.
    case person
  }

  /// How the drawing is shown as sizes change: as it opened, until the person pans or zooms,
  /// or a drag moves something.
  var following = Following.opening

  /// The place a press, or the first new scene since the person last moved the canvas, left.
  /// Every scene after it is held to it, never to the scene before, so rounding cannot add up.
  var hold: CanvasHold?

  /// Whether the left button is down.
  var isPressing = false

  /// Whether a new scene is being shown. The canvas moving for any other reason (a pan, a
  /// zoom, the window) lets go of the hold.
  var isShowingScene = false

  /// The zoom the drawing was last asked to draw at.
  private var drawnMagnification: CGFloat = 1

  /// The glide under way, if any.
  private var glide: CanvasGlide?

  /// The changes from outside playing and waiting, each with the scene it came with.
  var motions = MotionQueue<LandedChange>()

  /// The number of the newest change from outside the canvas has been handed, if any.
  var seenChange: Int?

  /// The scene the canvas was last handed, which it draws once nothing waits.
  var handedScene: DiagramScene?

  /// What the burst of changes from outside landing now has the canvas follow.
  var followedBurst = FollowedBurst()

  /// The items changed from outside out of view that the person has not seen since.
  var unseen = UnseenChanges()

  /// The agent known to have made the newest change from outside of each item, as far as the
  /// canvas has heard, for the ring a line of Recent Changes plays. Kept in memory only.
  var changeOwners: [ItemIdentifier: ChangeOwner] = [:]

  /// Plays the rings round the items changed out of view in the display link's place, when set,
  /// as a test does: moved along in seconds from when the newest ring began.
  var unseenPlayer: GlidePlayer?

  /// The display link playing those rings, when no player is set, while they play.
  var unseenLink: MotionLink?

  /// How many runs of those rings have begun, which tells a replaced run's end from the newest's.
  var unseenRunsBegun = 0

  /// How far along the newest run of those rings is, in seconds.
  var unseenSeconds: CGFloat = 0

  /// What moves the agents' flags.
  var flagPlaying = FlagPlaying()

  /// Plays each change's motion in the display link's place, when set, as a test does: as for a
  /// glide, but moved along in seconds from the motion's start.
  var arrivalPlayer: GlidePlayer?

  /// How high a strip along the bottom of the room the window's floating bars cover, in points
  /// on screen. Zoom to Fit, Zoom to Selection and a reveal keep what they show clear of it, and
  /// a fitted drawing fits again when it changes.
  var coveredBottom: CGFloat = 0 {
    didSet {
      if coveredBottom != oldValue, following == .whole {
        stopGliding()
        fit()
      }
      lookAtUnseen()
    }
  }

  /// The motion of a change from outside, held at its start or playing, if any.
  var arrival: CanvasArrival?

  /// How many motions have begun, which tells the end of one that was cut short from the
  /// newest one's.
  var arrivalsBegun = 0

  /// The display link playing the motion, when no arrival player is set, while it plays.
  var motionLink: MotionLink?

  /// Makes a redraw's two pictures, `ScenePicture` in the app; a test may count them.
  var redrawPictureMaker: any ScenePictureMaking = ScenePictureMaker()

  /// What the clip view showed when the redraw playing made its pictures, if one plays: a scroll,
  /// a zoom or a resize that moves it ends the redraw.
  var redrawShown: CGRect?

  /// How far along its motion the canvas is, in seconds from its start: one even clock.
  var motionSeconds: CGFloat = 0 {
    didSet {
      showArrival()
    }
  }

  /// Plays each glide in AppKit's animator's place, when set, as a test does. Unset, as in the
  /// app, AppKit's animator plays it as real time passes.
  var glidePlayer: GlidePlayer?

  /// How many glides have begun. A glide that is replaced or stopped part way still reports
  /// its ending, and this tells that ending from the newest glide's.
  private var glidesBegun = 0

  /// How far along its glide the canvas is, from 0 to 1. AppKit moves it a frame at a time,
  /// and each frame is one small zoom about the glide's point.
  @objc
  dynamic var glideProgress: CGFloat = 1 {
    didSet {
      guard let glide else {
        return
      }

      show(glide, at: glideProgress)
    }
  }

  /// Whether a zoom a control asks for glides: only in a window, where there is someone to
  /// see it, and only when the person has not asked for less motion.
  var glides: Bool {
    window != nil && !prefersLessMotion()
  }

  /// Whether the canvas is gliding to a zoom a control asked for.
  var isGliding: Bool {
    glide != nil
  }

  /// The zoom the canvas shows or, while it glides, the zoom it is going to.
  var zoomHeadedFor: CGFloat {
    glide?.to ?? magnification
  }

  /// The room and the drawing size the drawing was last placed for. It is placed again only
  /// when one of them changes, never on a layout pass alone, so a placing cannot fight a pinch.
  private var placedRoom = CGSize.zero
  private var placedDrawing = CGSize.zero

  override var contentInsets: NSEdgeInsets {
    didSet {
      followIfSizesChanged()
    }
  }

  override var scrollerStyle: NSScroller.Style {
    didSet {
      showBarsWhereDrawingIsBigger()
    }
  }

  /// A canvas showing the scene, drawn by the given view or by one of its own, its grid's
  /// backdrop the given view or one of its own.
  init(
    scene: DiagramScene,
    drawing: SceneDrawingView? = nil,
    backdrop: GridBackdropView? = nil,
  ) {
    self.drawing = drawing ?? SceneDrawingView(scene: scene)
    self.backdrop = backdrop ?? GridBackdropView()
    super.init(frame: .zero)

    self.drawing.setFrameSize(DiagramCanvas.contentSize(of: scene))
    contentView = RoamingClipView()
    documentView = self.drawing
    watchDrawing()

    borderType = .noBorder
    focusRingType = .none
    hasHorizontalScroller = true
    hasVerticalScroller = true
    autohidesScrollers = true
    drawsBackground = true
    backgroundColor = Self.canvasBackground

    // It stops dead at the limits and stays where the person left it, with no stretch past
    // them and no pull back; one swipe can move it across and down at once.
    horizontalScrollElasticity = .none
    verticalScrollElasticity = .none
    usesPredominantAxisScrolling = false

    allowsMagnification = true
    minMagnification = Self.zoomRange.lowerBound
    maxMagnification = Self.zoomRange.upperBound

    let signals = [
      NSScrollView.willStartLiveScrollNotification,
      NSScrollView.didLiveScrollNotification,
      NSScrollView.willStartLiveMagnifyNotification,
    ]
    for signal in signals {
      NotificationCenter.default.addObserver(
        self,
        selector: #selector(personMovedCanvas),
        name: signal,
        object: self,
      )
    }

    // A zoom changes the area the clip view shows, whoever asked for it: a pinch, a
    // double-tap, a fit or a zoom control. So this one signal keeps the control in step.
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(shownAreaChanged),
      name: NSView.boundsDidChangeNotification,
      object: contentView,
    )
  }

  @available(*, unavailable)
  required init?(coder _: NSCoder) {
    fatalError("CanvasScrollView is made in code, never from an archive.")
  }

  override static func defaultAnimation(forKey key: NSAnimatablePropertyKey) -> Any? {
    if key == #keyPath(CanvasScrollView.glideProgress) {
      return CABasicAnimation()
    }

    return super.defaultAnimation(forKey: key)
  }

  override func setFrameSize(_ newSize: NSSize) {
    super.setFrameSize(newSize)
    followIfSizesChanged()
  }

  override func layout() {
    super.layout()
    followIfSizesChanged()
  }

  override func tile() {
    super.tile()
    fitBackdrop()
  }

  override func smartMagnify(with event: NSEvent) {
    following = .person
    hold = nil
    stopGliding()
    super.smartMagnify(with: event)
  }

  /// Zooms to the given amount, held within the limits, about the middle of the room. It is
  /// the person's own doing, as a pinch is, so the drawing stops following the window.
  func zoom(to amount: CGFloat) {
    following = .person
    hold = nil
    let target = min(max(amount, minMagnification), maxMagnification)
    let middle = middleOfRoom
    let glide = ZoomGlide(
      from: magnification,
      showingFrom: contentView.bounds.origin,
      to: target,
      holding: middle,
    )
    guard glides, let glide else {
      stopGliding()
      setMagnification(target, centeredAt: middle)
      return
    }

    start(.zoom(glide))
  }

  /// Shows the whole drawing, never above actual size, in the middle of the room, and keeps
  /// it whole as the window changes size until the person next pans or zooms.
  func showWhole() {
    following = .whole
    hold = nil
    glide(toShow: drawing.frame, upTo: 1, centring: false)
  }

  @objc
  private func personMovedCanvas(_: Notification) {
    following = .person
    hold = nil
    stopGliding()
  }

  @objc
  private func shownAreaChanged(_: Notification) {
    endRedrawShownMoved()
    if !isShowingScene {
      hold = nil
    }
    zoom?.follow(zoomHeadedFor)
    lookAtUnseen()
    showBarsWhereDrawingIsBigger()
    markBackdrop()

    if magnification != drawnMagnification {
      drawnMagnification = magnification
      drawing.drawAgain()
    }
  }

  /// Begins a glide, in place of any glide under way, which lets items held back for that one
  /// arrive. The zoom control reads where the canvas is going from the first moment.
  func start(_ glide: CanvasGlide) {
    if self.glide != nil {
      glideLeft()
    }
    glidesBegun += 1
    let number = glidesBegun
    self.glide = glide
    glideProgress = 0
    zoom?.follow(glide.to)
    play(glideNumber: number)
  }

  /// A glide ran to its end. The newest one comes to rest exactly where it was going, which
  /// its last frame has normally reached already; an older one that was replaced or stopped
  /// part way has nothing left to do. Items held back for the glide then arrive.
  func glideEnded(_ number: Int) {
    guard number == glidesBegun, let ended = glide else {
      return
    }

    glide = nil
    if following == .person {
      show(ended, at: 1)
    } else {
      follow()
    }
    zoom?.follow(magnification)
    lookAtUnseen()
    glideLeft()
  }

  /// Shows the drawing as a glide has it part of the way along, from 0 to 1.
  private func show(
    _ glide: CanvasGlide,
    at progress: CGFloat,
  ) {
    let view = glide.view(at: progress)
    magnification = view.zoom
    hold = nil

    var shown = contentView.bounds
    shown.origin = view.origin
    contentView.scroll(to: contentView.constrainBoundsRect(shown).origin)
    reflectScrolledClipView(contentView)
  }

  /// Ends a glide where it is, for the person's own pan or pinch, or a fresh fit, to take
  /// over. Any frames AppKit still has to play find no glide and move nothing. Items held back
  /// for the glide then arrive.
  func stopGliding() {
    guard glide != nil else {
      return
    }

    glide = nil
    zoom?.follow(magnification)
    lookAtUnseen()
    glideLeft()
  }

  /// Shows the drawing again as it opened, or whole after Zoom to Fit, when the room or the
  /// drawing has changed size since it was last placed, unless the person has moved it.
  func followIfSizesChanged() {
    let room = room
    let size = drawing.frame.size
    guard room != placedRoom || size != placedDrawing else {
      return
    }

    placedRoom = room
    placedDrawing = size
    follow()
    lookAtUnseen()
    showBarsWhereDrawingIsBigger()
  }

  /// Shows the drawing at once as the following rule asks, ending any glide under way: as it
  /// opened, or whole after Zoom to Fit. Where the person left it, nothing moves.
  func follow() {
    switch following {
    case .opening:
      stopGliding()
      place(at: 1, within: room)
    case .whole:
      stopGliding()
      fit()
    case .person:
      // Where the person left it: the clip view pulls it in only as far as the new limits
      // need.
      break
    }
  }
}
