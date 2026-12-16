import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram

/// Paints the items a change from outside is taking away, each at its look, from the scene the
/// canvas drew before, with the pictures its cards were last drawn with; the group frames among
/// them the drawing paints among its own frames instead (`framesLeaving`). It lies over the
/// drawing, across the whole area of the scene before, so an item past the new drawing's edge is
/// drawn whole without the drawing, or the range the canvas scrolls over, growing. Hidden while
/// nothing leaves; it never takes a click.
final class LeavingItemsView: NSView {
  /// How each leaving item is painted; none hides the view. Only the areas of the items whose
  /// look changed are drawn again: the group frames among them in the drawing beneath.
  var looks: [ItemIdentifier: ItemLook] = [:] {
    didSet {
      isHidden = looks.isEmpty
      let moved = Set(looks.keys).union(oldValue.keys).filter { item in
        looks[item] != oldValue[item]
      }
      guard let scene, !moved.isEmpty else {
        return
      }

      let painter = ScenePainter(appearance: .light)
      let origin = CanvasArea.rect(around: scene).origin
      for item in moved.subtracting(frames) {
        if let area = painter.paintedArea(of: item, in: scene) {
          setNeedsDisplay(area.offsetBy(dx: -origin.x, dy: -origin.y))
        }
      }
      (superview as? SceneDrawingView)?.markForDrawing(moved.intersection(frames), in: [scene])
    }
  }

  /// The looks of the group frames leaving, which the drawing paints among its own frames.
  var frameLooks: [ItemIdentifier: ItemLook] {
    looks.filter { item, _ in
      frames.contains(item)
    }
  }

  /// The group frames leaving, for the drawing to paint among its own frames, if any.
  var framesLeaving: FramesLeaving? {
    let looks = frameLooks
    guard let scene, !looks.isEmpty else {
      return nil
    }

    return FramesLeaving(scene: scene, looks: looks)
  }

  /// The pictures the leaving cards are painted with, by the card's id.
  private(set) var pictures: [ItemIdentifier: FigurePicture] = [:]

  /// The scene the leaving items are painted from, if any.
  private(set) var scene: DiagramScene?

  /// The group frames of that scene.
  private var frames: Set<ItemIdentifier> = []

  /// Where the icons' SF Symbol images are made once and kept.
  var symbols = SymbolImages.shared

  override var isFlipped: Bool {
    true
  }

  override init(frame: NSRect) {
    super.init(frame: frame)
    isHidden = true
  }

  @available(*, unavailable)
  required init?(coder _: NSCoder) {
    fatalError("LeavingItemsView is made in code, never from an archive.")
  }

  /// Holds the scene before, and the pictures its cards were last drawn with, over the drawing
  /// of the scene after: laid across the scene before's area, wherever that is from the area
  /// the drawing shows.
  func hold(
    _ before: DiagramScene,
    pictures: [ItemIdentifier: FigurePicture],
    over after: DiagramScene,
  ) {
    let area = CanvasArea.rect(around: before)
    let shown = CanvasArea.rect(around: after)
    scene = before
    frames = Set(before.shapes.filter { $0.form == .frame }.map(\.id))
    self.pictures = pictures
    frame = CGRect(
      x: area.minX - shown.minX,
      y: area.minY - shown.minY,
      width: area.width,
      height: area.height,
    )
    needsDisplay = true
  }

  /// Lets go of the scene before, its pictures and every look: nothing leaves any more.
  func letGo() {
    looks = [:]
    scene = nil
    frames = []
    pictures = [:]
  }

  override func hitTest(_: NSPoint) -> NSView? {
    nil
  }

  override func draw(_ dirtyRect: NSRect) {
    guard let scene, let context = NSGraphicsContext.current?.cgContext else {
      return
    }

    let isDark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
    let area = CanvasArea.rect(around: scene)
    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.translateBy(x: -area.minX, y: -area.minY)
    ScenePainter(appearance: isDark ? .dark : .light)
      .keepingSymbols(of: [scene], in: symbols)
      .drawing(only: [dirtyRect.offsetBy(dx: area.minX, dy: area.minY)])
      .paintLeaving(
        scene,
        in: context,
        looks: looks.filter { item, _ in
          !frames.contains(item)
        },
        pictures: pictures,
      )
  }
}
