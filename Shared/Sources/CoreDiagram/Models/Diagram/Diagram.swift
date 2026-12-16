/// A whole diagram: its title, its flow direction, and its shapes, connectors, notes and
/// figures.
///
/// A diagram is read-only from outside. It is made either empty or checked against every
/// rule, so a diagram that breaks a rule cannot exist.
public struct Diagram: Equatable, Sendable {
  /// The smallest width or height a shape may be given.
  public static let minimumShapeSide: Double = 40

  /// The largest width or height a shape may be given.
  public static let maximumShapeSide: Double = 2000

  /// The most UTF-16 units a figure's title may have.
  public static let maximumFigureTitleLength = 120

  /// The most UTF-16 units a figure's source may have, as Mermaid counts its text.
  public static let maximumFigureSourceLength = 20000

  /// The most figures a diagram may have. Each is drawn in a web view, so a file cannot ask
  /// for more drawings than a person would ever lay out on one canvas.
  public static let maximumFigureCount = 100

  /// The diagram's title.
  public private(set) var title: String

  /// The way the diagram mainly flows, a hint for auto-layout.
  public private(set) var direction: FlowDirection

  /// The diagram's shapes, in order.
  public private(set) var shapes: [DiagramShape]

  /// The diagram's connectors, in order.
  public private(set) var connectors: [DiagramConnector]

  /// The diagram's notes, in order.
  public private(set) var notes: [DiagramNote]

  /// The diagram's figures, in order.
  public private(set) var figures: [DiagramFigure]

  /// Creates an empty diagram.
  public init(
    title: String,
    direction: FlowDirection,
  ) {
    self.title = title
    self.direction = direction
    shapes = []
    connectors = []
    notes = []
    figures = []
  }

  /// Creates a diagram with no figures from its other items, checking every rule, as
  /// `init(title:direction:shapes:connectors:notes:figures:)` checks it.
  ///
  /// - Throws: The `DiagramError` naming the first broken rule and the ids involved.
  public init(
    title: String,
    direction: FlowDirection,
    shapes: [DiagramShape],
    connectors: [DiagramConnector],
    notes: [DiagramNote],
  ) throws(DiagramError) {
    try self.init(
      title: title,
      direction: direction,
      shapes: shapes,
      connectors: connectors,
      notes: notes,
      figures: [],
    )
  }

  /// Creates a diagram from its items, checking every rule.
  ///
  /// The rules are checked in a fixed order, items in array order (shapes, then connectors,
  /// then notes, then figures), and the first broken rule found is the one thrown.
  ///
  /// - Throws: The `DiagramError` naming the first broken rule and the ids involved.
  public init(
    title: String,
    direction: FlowDirection,
    shapes: [DiagramShape],
    connectors: [DiagramConnector],
    notes: [DiagramNote],
    figures: [DiagramFigure],
  ) throws(DiagramError) {
    try DiagramValidator(
      shapes: shapes,
      connectors: connectors,
      notes: notes,
      figures: figures,
    ).validate()

    self.title = title
    self.direction = direction
    self.shapes = shapes
    self.connectors = connectors
    self.notes = notes
    self.figures = figures
  }
}
