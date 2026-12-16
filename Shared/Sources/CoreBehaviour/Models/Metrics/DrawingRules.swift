import CoreDiagram

/// How stored values are drawn where the drawing differs from what is stored.
///
/// Each rule is one small function, so any of them can be changed here alone. Everything else
/// passes stored values through untouched, and a colour that is not stored stays not stored:
/// the painter draws the app's own.
enum DrawingRules {
  static let minimumBadgeOutlineWidth = 1.5

  /// Rule 1: the icon is drawn in the stored outline colour at full opacity; with no
  /// outline colour stored it has none either.
  static func iconColor(for shape: DiagramShape) -> DiagramColor? {
    var color = shape.outline.color
    color?.opacity = 1
    return color
  }

  /// Rule 2: a shape with a badge has its outline drawn in the badge's colour, at least
  /// 1.5 wide.
  static func outline(
    _ outline: DiagramStroke,
    withBadge badge: DiagramBadge?,
  ) -> DiagramStroke {
    guard let badge else {
      return outline
    }

    var drawn = outline
    drawn.color = badge.color
    drawn.width = max(minimumBadgeOutlineWidth, outline.width)
    return drawn
  }

  /// Rule 3: a crossed-out shape has its outline drawn dashed.
  static func outline(
    _ outline: DiagramStroke,
    isCrossedOut: Bool,
  ) -> DiagramStroke {
    guard isCrossedOut else {
      return outline
    }

    var drawn = outline
    drawn.pattern = .dashed
    return drawn
  }

  /// Rule 3: a crossed-out shape has its title struck through.
  static func isTitleStruckThrough(_ shape: DiagramShape) -> Bool {
    shape.isCrossedOut
  }

  /// Rule 3: a crossed-out connector has its label struck through.
  static func isLabelStruckThrough(_ connector: DiagramConnector) -> Bool {
    connector.isCrossedOut
  }

  /// A connector's line as drawn, after rules 2 and 3.
  static func line(for connector: DiagramConnector) -> DiagramStroke {
    outline(
      outline(connector.line, withBadge: connector.badge),
      isCrossedOut: connector.isCrossedOut,
    )
  }

  /// The outline as drawn, after rules 2 and 3.
  static func outline(for shape: DiagramShape) -> DiagramStroke {
    outline(
      outline(shape.outline, withBadge: shape.badge),
      isCrossedOut: shape.isCrossedOut,
    )
  }
}
