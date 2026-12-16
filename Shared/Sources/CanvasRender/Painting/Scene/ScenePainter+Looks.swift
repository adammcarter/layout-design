import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics

extension ScenePainter {
  /// How far past what an item paints its layers reach besides, for the soft edge Core Graphics
  /// gives a shape or a glyph.
  static let layerSlack = 2.0

  /// How far a note card's shadow reaches past the card: its drop and twice its blur, past which
  /// none of it reaches a level of any pixel.
  static var noteShadowReach: Double {
    noteShadowDrop + 2 * noteShadowBlur
  }

  /// How far a frame title's capsule reaches past its text, across and down.
  static let frameTitleRoom = (across: 8.0, down: 3.0)

  /// Paints what `body` paints at the look, if there is one: as one layer at the opacity, so
  /// nothing shows at none, scaled about the centre, the layer no larger than the area. With no
  /// look it is painted exactly as `body` paints it.
  func painting(
    _ look: ItemLook?,
    about centre: Point,
    within area: CGRect,
    in context: CGContext,
    body: () -> Void,
  ) {
    guard let look else {
      body()
      return
    }

    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.translateBy(x: centre.x, y: centre.y)
    context.scaleBy(x: look.scale, y: look.scale)
    context.translateBy(x: -centre.x, y: -centre.y)
    context.clip(to: area)
    context.setAlpha(look.opacity)
    context.beginTransparencyLayer(auxiliaryInfo: nil)
    body()
    context.endTransparencyLayer()
  }

  /// The area an item's layers cover: the rectangles it paints in, each already grown by how far
  /// its strokes, heads and shadow reach, joined, with `layerSlack` all round. A layer covers
  /// only so much, so a change of many items never makes a layer the size of the whole drawing
  /// for each.
  static func layerArea(_ rects: [Rect?]) -> CGRect {
    let painted = rects.compactMap(\.self)
    guard let first = painted.first else {
      return .infinite
    }

    return painted.dropFirst().reduce(first) { area, rect in
      area.union(rect)
    }
    .cgRect.insetBy(dx: -layerSlack, dy: -layerSlack)
  }

  /// The box round the points, if there are any, grown by the reach all round.
  static func box(
    round points: [Point],
    reaching reach: Double = 0,
  ) -> Rect? {
    guard let first = points.first else {
      return nil
    }

    let start = Rect(x: first.x, y: first.y, width: 0, height: 0)
    return points.dropFirst().reduce(start) { box, point in
      box.union(Rect(x: point.x, y: point.y, width: 0, height: 0))
    }
    .insetBy(horizontal: -reach, vertical: -reach)
  }

  /// How far a connector's paint reaches past its route: half its line's width each side; and
  /// past an open head's corners, half the width it is stroked at, and past its tip the length
  /// of the mitre there, while Core Graphics mitres it (up to ten times the half width). An end
  /// head drawn part way rides a point of the route, so the route is grown by the head's own
  /// length too.
  static func reach(of connector: SceneConnector) -> Double {
    let half = connector.line.width / 2
    let heads = [connector.startHead, connector.endHead].compactMap(\.self).map { head in
      Self.length(of: head) + Self.reach(of: head, lineWidth: connector.line.width)
    }
    return ([half] + heads).max() ?? half
  }

  /// How far an open head's stroke reaches past its corners and tip; none for a filled head.
  private static func reach(
    of head: SceneHead,
    lineWidth: Double,
  ) -> Double {
    guard head.head == .open else {
      return 0
    }

    let half = max(lineWidth, 1) / 2
    let left = (x: head.leftCorner.x - head.tip.x, y: head.leftCorner.y - head.tip.y)
    let right = (x: head.rightCorner.x - head.tip.x, y: head.rightCorner.y - head.tip.y)
    let angle = abs(atan2(left.x * right.y - left.y * right.x, left.x * right.x + left.y * right.y))
    let mitre = 1 / max(sin(angle / 2), 0.000001)
    return mitre <= mitreLimit ? half * mitre : half
  }

  /// The longest of a head's sides from its tip.
  private static func length(of head: SceneHead) -> Double {
    max(
      hypot(head.leftCorner.x - head.tip.x, head.leftCorner.y - head.tip.y),
      hypot(head.rightCorner.x - head.tip.x, head.rightCorner.y - head.tip.y),
    )
  }

  /// The longest mitre, as a share of half the stroke's width, Core Graphics draws by default
  /// before it bevels a join instead.
  private static let mitreLimit = 10.0

  /// The rectangles a connector paints in: its route grown by its reach, its label and its
  /// badge.
  static func rects(of connector: SceneConnector?) -> [Rect?] {
    guard let connector else {
      return []
    }

    return [
      box(round: connector.points, reaching: reach(of: connector)),
      connector.label?.frame,
      connector.badge?.frame,
    ] + (connector.label?.texts.map(\.frame) ?? [])
  }

  /// The rectangles a note paints in: its card grown by its shadow, its texts, and its pin's
  /// line with the dot at its end.
  static func rects(of note: SceneNote?) -> [Rect?] {
    guard let note else {
      return []
    }

    let card = note.frame.insetBy(horizontal: -noteShadowReach, vertical: -noteShadowReach)
    let pin = note.pin.flatMap { pin in
      box(round: [pin.start, pin.end], reaching: pinDotRadius)
    }
    return [card, pin] + note.texts.map(\.frame)
  }

  /// The rectangles a shape paints in: its frame, which its outline is drawn inside, its icon,
  /// its texts, a frame title with its capsule, and its badge.
  static func rects(of shape: SceneShape?) -> [Rect?] {
    guard let shape else {
      return []
    }

    let texts = shape.texts.map { text in
      text.role == .frameTitle
        ? text.frame.insetBy(horizontal: -frameTitleRoom.across, vertical: -frameTitleRoom.down)
        : text.frame
    }
    return [shape.frame, shape.icon?.frame, shape.badge?.frame] + texts
  }

  /// The rectangles a figure paints in: its card, which its outline is drawn inside and its
  /// picture within, and its title.
  static func rects(of figure: SceneFigure?) -> [Rect?] {
    guard let figure else {
      return []
    }

    return [figure.frame, figure.pictureFrame, figure.title?.frame]
  }

  /// The area of the scene, in its own units, that painting the item with the identifier can
  /// touch, whatever its look, its cross-fade or its change ring: the area its layers cover,
  /// grown for a shape, note or card by how far its ring stands out. None when the scene has no
  /// item under the identifier.
  public func paintedArea(
    of item: ItemIdentifier,
    in scene: DiagramScene,
  ) -> CGRect? {
    let ring = (Self.changeRingGap + Self.changeRingWidth) / zoom + Self.layerSlack
    let ringed = { (frame: Rect) -> Rect in
      frame.insetBy(horizontal: -ring, vertical: -ring)
    }
    var rects: [Rect?] = []
    for shape in scene.shapes where shape.id == item {
      rects += Self.rects(of: shape) + [ringed(shape.frame)]
    }
    for connector in scene.connectors where connector.id == item {
      rects += Self.rects(of: connector)
    }
    for note in scene.notes where note.id == item {
      rects += Self.rects(of: note) + [ringed(note.frame)]
    }
    for figure in scene.figures where figure.id == item {
      rects += Self.rects(of: figure) + [ringed(figure.frame)]
    }
    return rects.isEmpty ? nil : Self.layerArea(rects)
  }

  /// The middle of the box round a connector's line.
  static func centre(of connector: SceneConnector) -> Point {
    let across = connector.points.map(\.x)
    let down = connector.points.map(\.y)
    return Point(
      x: ((across.min() ?? 0) + (across.max() ?? 0)) / 2,
      y: ((down.min() ?? 0) + (down.max() ?? 0)) / 2,
    )
  }
}
