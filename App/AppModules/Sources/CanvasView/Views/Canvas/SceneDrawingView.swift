import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram

/// The AppKit view that draws a scene with `ScenePainter` for its effective appearance, a
/// selected shape's ring in the Mac's accent colour at the canvas's zoom.
class SceneDrawingView: NSView {
  /// The grid painted behind the scene inside the drawing; none paints no grid. The scroll view
  /// sets it (`CanvasScrollView.grid`), and paints the room past the drawing.
  var grid: CanvasGrid? {
    didSet {
      if grid != oldValue {
        needsDisplay = true
      }
    }
  }

  /// Told when a new scene moves the area's origin, so what lies past the drawing is painted
  /// again in step with it.
  var areaMoved: (@MainActor () -> Void)?

  /// The items a change from outside is taking away, painted over the drawing from the scene
  /// before; it may reach past the drawing's own bounds, which do not clip it.
  let leaving = LeavingItemsView()

  /// A redraw, fading the whole drawing between pictures of the scene before and the scene
  /// after, shown over the drawing and what leaves while one is held or plays.
  let redraw = RedrawView()

  /// The agents' flags, over the drawing, what leaves and a redraw alike.
  let flagsView = FlagsView()

  /// Where the icons' SF Symbol images are made once and kept: the app's one store unless
  /// another is given.
  let symbols: SymbolImages

  /// The picture each figure of the scene was last drawn with, by the figure's id: kept while the
  /// figure is in the scene, even once the window has dropped it, so a card taken away can leave
  /// with its picture.
  private(set) var lastPictures: [ItemIdentifier: FigurePicture] = [:]

  /// How the items arriving are painted, each at its look; none paints every item as it is.
  /// Only the areas of the items whose look changed are drawn again.
  var looks: [ItemIdentifier: ItemLook] = [:] {
    didSet {
      let moved = Set(looks.keys).union(oldValue.keys).filter { item in
        looks[item] != oldValue[item]
      }
      markForDrawing(moved, in: [scene])
      if !moved.isEmpty, !flags.isEmpty || flagMotion.isMoving {
        markFlagsForDrawing()
      }
    }
  }

  /// How the items a change from outside altered are painted, cross-fading from the scene
  /// before, and the rings round those whose content it changed; none paints every item as it is.
  /// Only the areas of the items whose cross-fade or ring changed are drawn again, as both scenes
  /// place them.
  var changing: ChangingLooks? {
    didSet {
      guard changing != oldValue else {
        return
      }
      guard changing?.before == oldValue?.before || changing == nil || oldValue == nil else {
        needsDisplay = true
        return
      }

      let new = changing ?? ChangingLooks(before: scene)
      let old = oldValue ?? ChangingLooks(before: scene)
      let items = Set(new.progress.keys).union(old.progress.keys).filter { item in
        new.progress[item] != old.progress[item]
      }
      .union(Set(new.rings.keys).union(old.rings.keys).filter { item in
        new.rings[item] != old.rings[item]
      })
      markForDrawing(items, in: [scene, new.before, old.before])
      if new.rings != old.rings {
        markRingTabs(
          before: ringsShown(changing: oldValue, unseen: unseenRings),
          after: ringsShown(changing: changing, unseen: unseenRings),
        )
      }
    }
  }

  /// The change ring round each item changed out of view that has just come into view, by its
  /// opacity (`UnseenChanges`). Only the areas of the items whose ring changed are drawn again.
  var unseenRings: [ItemIdentifier: Double] = [:] {
    didSet {
      let changed = Set(unseenRings.keys).union(oldValue.keys).filter { item in
        unseenRings[item] != oldValue[item]
      }
      markForDrawing(changed, in: [scene])
      if !changed.isEmpty {
        markRingTabs(
          before: ringsShown(changing: changing, unseen: oldValue),
          after: ringsShown(changing: changing, unseen: unseenRings),
        )
      }
    }
  }

  /// How many items' parts the last drawing painted, and the rectangles of the view it drew:
  /// what a test reads to tell that only what moves is painted.
  private(set) var lastDrawing = (painted: 0, rects: [CGRect]())

  /// Told each time the view has drawn, once its painting is done: the picture is then on its
  /// way to the screen.
  var drawn: (@MainActor () -> Void)?

  /// Each figure's picture, by the figure's id; a figure with none is drawn pending. Each keeps its
  /// parsed page, so drawing again never parses it again.
  var pictures: [ItemIdentifier: FigurePicture] = [:] {
    didSet {
      rememberPictures()
      if pictures != oldValue {
        needsDisplay = true
      }
    }
  }

  /// The flags of the agents working on the diagram, painted over everything round the items
  /// of the scene they name (`FlagLayout`). A flag whose items change moves there from where it
  /// is drawn (`FlagMotion`); only the areas it covered and covers are drawn again.
  var flags: [AgentFlag] = [] {
    didSet {
      if flags != oldValue {
        retargetFlags(from: oldValue)
      }
    }
  }

  /// How the flags move on their way to their items; at rest once each has arrived.
  var flagMotion = FlagMotion()

  /// Whether the flags only fade, never gliding, as the person has asked the Mac for less motion.
  var reducesFlagMotion: () -> Bool = {
    false
  }

  /// Told each time the flags are given new targets, so a moving flag is played.
  var flagsRetargeted: (@MainActor () -> Void)?

  /// The areas of the view the flags covered when last drawn, which are drawn again as they move.
  var flagAreas: [CGRect] = []

  /// The agent known to have made the change of each item, whose change ring then shows its
  /// colour and name; an item with none rings in grey.
  var ringOwners: [ItemIdentifier: ChangeOwner] = [:] {
    didSet {
      if ringOwners != oldValue {
        needsDisplay = true
      }
    }
  }

  var scene: DiagramScene {
    didSet {
      rememberPictures()
      if scene != oldValue {
        needsDisplay = true
        flagsView.needsDisplay = true
        if CanvasArea.rect(around: scene).origin != CanvasArea.rect(around: oldValue).origin {
          areaMoved?()
        }
        retargetFlags(scene: oldValue)
      }
    }
  }

  override var isFlipped: Bool {
    true
  }

  override var isOpaque: Bool {
    true
  }

  /// Light or dark, from the view's effective appearance.
  var canvasAppearance: CanvasAppearance {
    effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .dark : .light
  }

  init(
    scene: DiagramScene,
    symbols: SymbolImages = .shared,
  ) {
    self.scene = scene
    self.symbols = symbols
    super.init(frame: .zero)
    clipsToBounds = false
    leaving.symbols = symbols
    addSubview(leaving)
    addSubview(redraw)
    addSubview(flagsView)
  }

  @available(*, unavailable)
  required init?(coder _: NSCoder) {
    fatalError("SceneDrawingView is made in code, never from an archive.")
  }

  /// Keeps the pictures of the figures still in the scene, each the newest the window handed.
  private func rememberPictures() {
    let figures = Set(scene.figures.map(\.id))
    let kept = lastPictures.filter { figure, _ in
      figures.contains(figure)
    }
    lastPictures = kept.merging(pictures) { _, newer in
      newer
    }
  }

  override func viewDidChangeEffectiveAppearance() {
    super.viewDidChangeEffectiveAppearance()
    needsDisplay = true
  }

  /// Draws the scene afresh. The Mac keeps what the view drew and scales it as the canvas
  /// zooms, which keeps lines and text sharp but stretches an icon's picture; drawing again
  /// makes the icons sharp at the new zoom.
  func drawAgain() {
    needsDisplay = true
    flagsView.needsDisplay = true
  }

  override func setFrameSize(_ newSize: NSSize) {
    super.setFrameSize(newSize)
    fitFlagsView(around: flagAreas)
  }

  /// Marks for drawing again the areas of the view the items with the identifiers cover in each
  /// of the scenes, each item's area on its own, so items far apart never make the whole drawing
  /// between them drawn again.
  func markForDrawing(
    _ items: Set<ItemIdentifier>,
    in scenes: [DiagramScene],
  ) {
    guard !items.isEmpty else {
      return
    }

    let painter = ScenePainter(appearance: canvasAppearance, zoom: zoom)
    let origin = CanvasArea.rect(around: scene).origin
    for scene in scenes {
      for item in items {
        if let area = painter.paintedArea(of: item, in: scene) {
          setNeedsDisplay(area.offsetBy(dx: -origin.x, dy: -origin.y))
        }
      }
    }
  }

  /// The zoom the canvas shows the drawing at.
  private var zoom: Double {
    Double(enclosingScrollView?.magnification ?? 1)
  }

  /// The painter the view paints the scenes with: its appearance, the Mac's accent colour, the
  /// canvas's zoom and the grid, the icons of the scenes kept in the view's store.
  func livePainter(for scenes: [DiagramScene]) -> ScenePainter {
    var accent: CGColor?
    effectiveAppearance.performAsCurrentDrawingAppearance {
      accent = NSColor.controlAccentColor.cgColor
    }
    return ScenePainter(
      appearance: canvasAppearance,
      accent: accent,
      zoom: zoom,
    )
    .showingGrid(grid)
    .keepingSymbols(of: scenes, in: symbols)
  }

  /// Each flag colour as the system colour of its name, for the view's appearance.
  var flagColors: [AgentFlag.Color: CGColor] {
    var colors: [AgentFlag.Color: CGColor] = [:]
    effectiveAppearance.performAsCurrentDrawingAppearance {
      for color in AgentFlag.Color.allCases {
        colors[color] = color.systemColor.cgColor
      }
    }
    return colors
  }

  override func draw(_ dirtyRect: NSRect) {
    guard let context = NSGraphicsContext.current?.cgContext else {
      return
    }

    paint(in: context, rects: rectsBeingDrawn(within: dirtyRect))
    drawn?()
  }

  /// The rectangles AppKit is drawing, in the view's own points.
  private func rectsBeingDrawn(within dirtyRect: NSRect) -> [CGRect] {
    var list: UnsafePointer<NSRect>?
    var count = 0
    getRectsBeingDrawn(&list, count: &count)
    guard let list, count > 0 else {
      return [dirtyRect]
    }

    return Array(UnsafeBufferPointer(start: list, count: count))
  }

  /// Paints the canvas into the context, in the view's own points, and only the items whose
  /// painted areas touch the rectangles of the view.
  func paint(
    in context: CGContext,
    rects: [CGRect],
  ) {
    let origin = CanvasArea.rect(around: scene).origin
    let painter = livePainter(
      for: [scene] + [changing?.before, leaving.scene].compactMap(\.self),
    )
    .drawing(only: rects.map { rect in
      rect.offsetBy(dx: origin.x, dy: origin.y)
    })
    let painted = painter.paintCanvas(
      scene,
      in: context,
      looks: looks,
      pictures: pictures,
      changing: changing,
      framesLeaving: leaving.framesLeaving,
      rings: unseenRings,
      ringOwners: ringOwners,
      flags: flags,
      flagMotion: flagMotion,
      flagColors: ringOwners.isEmpty ? [:] : flagColors,
      paintsFlags: false,
    )
    lastDrawing = (painted, rects)
  }
}
