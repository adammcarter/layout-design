import CoreBehaviour
import CoreDiagram
import CoreGraphics
import CoreText

/// Paints a scene into a Core Graphics context: the one painting path, for the window and
/// for a picture file alike.
public struct ScenePainter: Sendable {
  let appearance: CanvasAppearance

  /// The SF Symbol images it paints icons with: those made already, and the maker of any other.
  var symbols: SymbolImageSet

  /// The colour of the ring round a selected shape, label or card, and of a selected
  /// connector's line; the canvas's own blue when none is given.
  let accent: CGColor?

  /// How many points on screen one unit of the scene takes, so the ring round a selected
  /// shape or card keeps its size on screen at any zoom.
  let zoom: Double

  /// The rectangles being drawn, in the scene's own units, if only they are: an item whose
  /// painted area touches none of them is not painted at all. Every item is painted when there
  /// are none.
  var drawingAreas: [CGRect]?

  /// The grid painted behind the scene wherever the canvas colour is painted, if any
  /// (`showingGrid(_:)`).
  var grid: CanvasGrid?

  /// The canvas background for this appearance. The painter never paints it itself; the
  /// caller does.
  public var canvasColor: CGColor {
    palette.canvas
  }

  var palette: CanvasPalette {
    CanvasPalette(appearance: appearance)
  }

  /// Creates a painter for the appearance. A selected shape's ring takes the accent colour,
  /// if one is given, and keeps its size on screen at the zoom. Icons are painted with the
  /// symbol images of the set, each made afresh unless another set is given.
  public init(
    appearance: CanvasAppearance,
    accent: CGColor? = nil,
    zoom: Double = 1,
    symbols: SymbolImageSet = SymbolImageSet(),
  ) {
    self.appearance = appearance
    self.accent = accent
    self.zoom = zoom
    self.symbols = symbols
  }

  /// Paints the scene, each item at its look, if it has one (`ItemLook`): the frames, then every
  /// connector's line and heads, then every other shape, then every connector's label and badge,
  /// then every figure's card with its picture from the pictures by its id (pending when it has
  /// none), then every note's pin, then every note's card, every text included, the one being
  /// edited in place too, each item the change in `changing` altered cross-faded in its own place
  /// from how the scene before drew it, then the change rings it gives, then a ring round every
  /// selected shape, every selected connector's label,
  /// every selected note's card and every selected figure's card, and round the target of an arrow
  /// being drawn, then the resize handles, then the selected shape's dot, then the arrow being
  /// drawn, then a drag's guides, then the selection box, if any; a selected connector's line and
  /// heads are in the accent colour. The context is in points, with the origin at the top-left and
  /// y growing down; nothing is painted outside what the scene holds, but for a card's soft shadow,
  /// a ring and a handle.
  /// It answers how many items' parts it painted: a connector's line and its label count apart,
  /// as do a note's pin and its card; the marks and rings are not counted.
  @discardableResult
  public func paint(
    _ scene: DiagramScene,
    in context: CGContext,
    looks: [ItemIdentifier: ItemLook] = [:],
    pictures: [ItemIdentifier: FigurePicture] = [:],
    changing: ChangingLooks? = nil,
  ) -> Int {
    paintScene(scene, in: context, looks: looks, pictures: pictures, changing: changing)
  }

  /// This painter, painting only the items whose painted area touches one of the rectangles, in
  /// the scene's own units: what is drawn inside them is exactly what painting everything draws
  /// there.
  public func drawing(only rects: [CGRect]) -> ScenePainter {
    var painter = self
    painter.drawingAreas = rects
    return painter
  }

  /// Whether an item painted inside the area touches what is being drawn.
  func isDrawn(_ area: CGRect) -> Bool {
    guard let drawingAreas else {
      return true
    }

    return drawingAreas.contains { rect in
      rect.intersects(area)
    }
  }

  /// What the change rings are painted with: the live flags, under which no ring shows, the
  /// owner of each item's change and the agents' colours.
  struct RingMarks {
    var flags: FlagLayout?
    var owners: [ItemIdentifier: ChangeOwner] = [:]
    var colors: [AgentFlag.Color: CGColor] = [:]
  }

  /// The scene as `paint` paints it, with the frames leaving among its own frames.
  private func paintScene(
    _ scene: DiagramScene,
    in context: CGContext,
    looks: [ItemIdentifier: ItemLook],
    pictures: [ItemIdentifier: FigurePicture],
    changing: ChangingLooks?,
    framesLeaving: FramesLeaving? = nil,
    rings: [ItemIdentifier: Double] = [:],
    marks: RingMarks = RingMarks(),
  ) -> Int {
    let painted = paintItems(
      of: scene,
      in: context,
      looks: looks,
      pictures: pictures,
      changing: changing,
      framesLeaving: framesLeaving,
    )
    let rings = (changing?.rings ?? [:]).merging(rings) { one, other in
      max(one, other)
    }
    let shown = marks.flags?.hidingRings(rings) ?? rings
    let split = FlagLayout.ringMarks(rings: shown, owners: marks.owners)
    paintChangeRings(of: scene, rings: split.grey, in: context)
    if !split.flags.isEmpty {
      paintFlags(
        FlagLayout(flags: split.flags, scene: scene, zoom: zoom),
        colors: marks.colors,
        opacities: shown,
        in: context,
      )
    }
    paintMarks(of: scene, in: context)
    return painted
  }

  /// Every item of the scene at its look, if it has one, each the change altered cross-faded
  /// from how the scene before drew it, with no marks; how many items' parts it painted.
  private func paintItems(
    of scene: DiagramScene,
    in context: CGContext,
    looks: [ItemIdentifier: ItemLook],
    pictures: [ItemIdentifier: FigurePicture],
    changing: ChangingLooks? = nil,
    framesLeaving: FramesLeaving? = nil,
  ) -> Int {
    var painted: [Bool] = []
    for (shape, leaving) in Self.frames(of: scene, with: framesLeaving) {
      painted.append(paint(
        shape,
        looks: leaving?.looks ?? looks,
        changing: leaving == nil ? changing : nil,
        in: context,
      ))
    }
    for connector in scene.connectors {
      painted.append(paintLine(of: connector, looks: looks, changing: changing, in: context))
    }
    for shape in scene.shapes where shape.form != .frame {
      painted.append(paint(shape, looks: looks, changing: changing, in: context))
    }
    for connector in scene.connectors {
      painted.append(paintLabel(of: connector, looks: looks, changing: changing, in: context))
    }
    for figure in scene.figures {
      painted.append(
        paint(figure, looks: looks, pictures: pictures, changing: changing, in: context),
      )
    }
    for note in scene.notes {
      painted.append(paintPin(of: note, looks: looks, changing: changing, in: context))
    }
    for note in scene.notes {
      painted.append(paintCard(of: note, looks: looks, changing: changing, in: context))
    }
    return painted.count { $0 }
  }

  /// Paints the items of the scene that have a look, each at its look, in the order `paint` paints
  /// them, and nothing else of it: no other item and no ring, handle or guide. A change's leaving
  /// items are painted so, from the scene before, each figure with its picture from the pictures.
  /// It answers how many items' parts it painted.
  @discardableResult
  public func paintLeaving(
    _ scene: DiagramScene,
    in context: CGContext,
    looks: [ItemIdentifier: ItemLook],
    pictures: [ItemIdentifier: FigurePicture] = [:],
  ) -> Int {
    let leaving = DiagramScene(
      shapes: scene.shapes.filter { looks[$0.id] != nil },
      connectors: scene.connectors.filter { looks[$0.id] != nil },
      notes: scene.notes.filter { looks[$0.id] != nil },
      figures: scene.figures.filter { looks[$0.id] != nil },
      bounds: scene.bounds,
    )
    return paintItems(of: leaving, in: context, looks: looks, pictures: pictures)
  }

  /// The marks over everything else: a ring round every selected shape, every selected connector's
  /// label, every selected note's card and every selected figure's card, and round the target of an
  /// arrow being drawn, then the resize handles, then the selected shape's dot, then the arrow
  /// being drawn, then a drag's guides, then the selection box, if any.
  private func paintMarks(
    of scene: DiagramScene,
    in context: CGContext,
  ) {
    for shape in scene.shapes where shape.isSelected || shape.id == scene.link?.target {
      paintSelection(of: shape, in: context)
    }
    for connector in scene.connectors where connector.isSelected {
      paintSelection(of: connector, in: context)
    }
    for note in scene.notes where note.isSelected {
      paintSelection(of: note, in: context)
    }
    for figure in scene.figures where figure.isSelected {
      paintSelection(of: figure, in: context)
    }
    for handle in scene.handles {
      paintHandle(handle, in: context)
    }
    if let dot = scene.linkDot {
      paintLinkDot(dot, in: context)
    }
    if let link = scene.link {
      paintLink(link, in: context)
    }
    for guide in scene.guides {
      paintGuide(guide, in: context)
    }
    if let box = scene.selectionBox {
      paintSelectionBox(box, in: context)
    }
  }

  /// Fills the canvas area with the canvas colour, then the painter's grid, if any, over the
  /// area, then paints the scene, each item at its look,
  /// each altered item cross-faded and ringed as `changing` says, and each figure with its
  /// picture, so that the area's top-left corner lands at the context's origin. The frames a
  /// change is taking away, if given, are painted among the scene's own frames
  /// (`FramesLeaving`). The rings, if given, are painted as change rings too, each at its
  /// opacity, each of an item with a known owner in that agent's colour with its name tab. The
  /// agents' flags, if given, are painted over everything in their colours, each where its
  /// motion, if given, draws it on its way to its items (`FlagMotion`), and no change ring shows
  /// on an item a flag is on (`FlagLayout`); a view painting the flags over its own subviews
  /// leaves them out and paints them itself (`paintFlags`). It answers how many items' parts it
  /// painted.
  @discardableResult
  public func paintCanvas(
    _ scene: DiagramScene,
    in context: CGContext,
    looks: [ItemIdentifier: ItemLook] = [:],
    pictures: [ItemIdentifier: FigurePicture] = [:],
    changing: ChangingLooks? = nil,
    framesLeaving: FramesLeaving? = nil,
    rings: [ItemIdentifier: Double] = [:],
    ringOwners: [ItemIdentifier: ChangeOwner] = [:],
    flags: [AgentFlag] = [],
    flagMotion: FlagMotion = FlagMotion(),
    flagColors: [AgentFlag.Color: CGColor] = [:],
    paintsFlags: Bool = true,
  ) -> Int {
    let area = CanvasArea.rect(around: scene)
    let origin = CanvasArea.scenePoint(at: .zero, in: scene)
    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.setFillColor(canvasColor)
    context.fill(CGRect(origin: .zero, size: area.size))
    context.translateBy(x: -origin.x, y: -origin.y)
    paintGrid(clippedTo: area, in: context)
    let layout = flags.isEmpty && !flagMotion.isMoving
      ? nil
      : FlagLayout(flags: flags, scene: scene, zoom: zoom, looks: looks)
    let painted = paintScene(
      scene,
      in: context,
      looks: looks,
      pictures: pictures,
      changing: changing,
      framesLeaving: framesLeaving,
      rings: rings,
      marks: RingMarks(flags: layout, owners: ringOwners, colors: flagColors),
    )
    if let layout, paintsFlags {
      paintFlags(flagMotion.drawn(toward: layout.drawnFlags), colors: flagColors, in: context)
    }
    return painted
  }

  /// The grid's dots touching the rectangle, in the scene's own units, none outside it.
  private func paintGrid(
    clippedTo rect: CGRect,
    in context: CGContext,
  ) {
    guard grid != nil else {
      return
    }

    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.clip(to: rect)
    paintGrid(across: rect, in: context)
  }

  /// The text colour of the role, as the painter draws it for this appearance.
  package func textColor(for role: TextRole) -> CGColor {
    palette.textColor(for: role)
  }

  /// The font of the role, as the painter draws it.
  public static func font(for role: TextRole) -> CTFont {
    TextStyle.font(for: role)
  }

  /// A shape: its body, its icon, its texts and its badge.
  func paint(
    _ shape: SceneShape,
    in context: CGContext,
  ) {
    paintBody(of: shape, in: context)
    if let icon = shape.icon {
      paintIcon(icon, in: context)
    }
    for text in shape.texts {
      if text.role == .frameTitle {
        paintLabel(under: text, in: context)
      }
      paintText(text, in: context)
    }
    if let badge = shape.badge {
      paintBadge(badge, in: context)
    }
  }
}
