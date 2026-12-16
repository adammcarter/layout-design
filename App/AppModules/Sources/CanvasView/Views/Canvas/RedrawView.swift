import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram

/// Shows a redraw, the whole drawing fading once from the scene before to the scene after, over
/// the drawing of the scene after. Held, and at the redraw's start, it paints the scene before
/// live, across both scenes' areas while held and across its pictures' part once it plays. Part
/// way, it draws the picture of the scene before and over it the picture of the scene after at
/// the progress; both are opaque, so each pixel is one minus the progress of the one and the
/// progress of the other, a pixel both cover stays whole and one they show the same never
/// changes. At the end it hides, and the drawing beneath paints
/// the scene after live. Hidden while no redraw is held; it never takes a click.
final class RedrawView: NSView {
  /// The scene before, painted live while held and at the start, if a redraw is held.
  private(set) var before: DiagramScene?

  /// The pictures the scene before's cards were last drawn with, by the card's id.
  private(set) var beforePictures: [ItemIdentifier: FigurePicture] = [:]

  /// The two pictures, once the redraw plays.
  private(set) var pictures: RedrawPictures?

  /// Where the drawing's own points start in the scene's: the top-left of the scene after's area.
  private var origin = CGPoint.zero

  /// How far the redraw has faded, from 0, the scene before, to 1, the scene after, which hides
  /// the view.
  var progress = 0.0 {
    didSet {
      isHidden = before == nil || progress >= 1
      if progress != oldValue {
        needsDisplay = true
      }
    }
  }

  /// Told when what the view shows would change under its pictures: the screen's pixels or the
  /// appearance.
  var shownChanged: (@MainActor () -> Void)?

  override var isFlipped: Bool {
    true
  }

  override init(frame: NSRect) {
    super.init(frame: frame)
    isHidden = true
  }

  @available(*, unavailable)
  required init?(coder _: NSCoder) {
    fatalError("RedrawView is made in code, never from an archive.")
  }

  /// Holds the scene before, with the pictures its cards were last drawn with, over the drawing
  /// of the scene after, laid across both scenes' areas and painted live.
  func hold(
    _ before: DiagramScene,
    pictures: [ItemIdentifier: FigurePicture],
    over after: DiagramScene,
  ) {
    let shown = CanvasArea.rect(around: after)
    origin = shown.origin
    self.before = before
    beforePictures = pictures
    self.pictures = nil
    frame = CanvasArea.rect(around: before).union(shown)
      .offsetBy(dx: -origin.x, dy: -origin.y)
    progress = 0
    isHidden = false
    needsDisplay = true
  }

  /// Plays the fade between the pictures, laid over the part of the canvas they show.
  func play(_ pictures: RedrawPictures) {
    self.pictures = pictures
    frame = pictures.area.offsetBy(dx: -origin.x, dy: -origin.y)
    needsDisplay = true
  }

  /// Lets go of the scene before and both pictures: nothing is redrawn any more.
  func letGo() {
    before = nil
    beforePictures = [:]
    pictures = nil
    progress = 0
    isHidden = true
  }

  override func hitTest(_: NSPoint) -> NSView? {
    nil
  }

  override func viewDidChangeBackingProperties() {
    super.viewDidChangeBackingProperties()
    shownChanged?()
  }

  override func viewDidChangeEffectiveAppearance() {
    super.viewDidChangeEffectiveAppearance()
    shownChanged?()
  }

  override func draw(_: NSRect) {
    guard let before, let context = NSGraphicsContext.current?.cgContext else {
      return
    }

    context.saveGState()
    defer {
      context.restoreGState()
    }

    guard let pictures else {
      paintLive(before, in: context)
      return
    }

    // Both pictures are opaque, the canvas colour under everything, so the after one at the
    // progress over the before one gives each pixel 1 - p of the one and p of the other: the two
    // added together, with no layer to pay for.
    context.translateBy(x: 0, y: bounds.height)
    context.scaleBy(x: 1, y: -1)
    context.setBlendMode(.copy)
    context.draw(pictures.before, in: bounds)
    context.setBlendMode(.normal)
    context.setAlpha(progress)
    context.draw(pictures.after, in: bounds)
  }

  /// The scene before, as the drawing paints a scene live: the canvas colour over the whole
  /// view, then the drawing's grid, if any, then the scene with the painter the drawing paints
  /// with.
  private func paintLive(
    _ scene: DiagramScene,
    in context: CGContext,
  ) {
    let drawing = superview as? SceneDrawingView
    let painter = drawing?.livePainter(for: [scene])
      ?? ScenePainter(appearance: .light)
    let shown = frame.offsetBy(dx: origin.x, dy: origin.y)
    context.translateBy(x: -shown.minX, y: -shown.minY)
    context.setFillColor(painter.canvasColor)
    context.fill(shown)
    painter.paintGrid(across: shown, in: context)
    painter.paint(scene, in: context, pictures: beforePictures)
  }
}
