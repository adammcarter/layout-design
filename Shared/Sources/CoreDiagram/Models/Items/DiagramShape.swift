import CoreGeometry

/// One shape in a diagram, with its style stored as plain values.
public struct DiagramShape: Equatable, Hashable, Sendable {
  /// The shape's identifier.
  public var id: ItemIdentifier

  /// The outline the shape is drawn with.
  public var form: ShapeForm

  /// The main text; empty means none.
  public var title: String

  /// The text under the title; empty means none.
  public var subtitle: String

  /// Further text; empty means none.
  public var detail: String

  /// The icon shown on the shape, if any.
  public var icon: DiagramIcon?

  /// The colour inside the shape; none when the diagram saves no colour and leaves it to
  /// the app.
  public var fill: DiagramColor?

  /// How the shape's outline is drawn.
  public var outline: DiagramStroke

  /// How rounded the corners are.
  public var cornerRadius: Double

  /// The badge shown on the shape, if any.
  public var badge: DiagramBadge?

  /// Whether the shape is drawn crossed out.
  public var isCrossedOut: Bool

  /// The frame the shape sits inside, if any.
  public var container: ItemIdentifier?

  /// Where the shape sits; none means it waits for auto-layout.
  public var position: DiagramPosition?

  /// The shape's size; none means it fits its text.
  public var size: Size?

  /// The name of the preset the shape came from, if any; stored, never interpreted.
  public var presetName: PresetName?

  /// Creates a value from every one of its fields.
  public init(
    id: ItemIdentifier,
    form: ShapeForm,
    title: String,
    subtitle: String,
    detail: String,
    icon: DiagramIcon?,
    fill: DiagramColor?,
    outline: DiagramStroke,
    cornerRadius: Double,
    badge: DiagramBadge?,
    isCrossedOut: Bool,
    container: ItemIdentifier?,
    position: DiagramPosition?,
    size: Size?,
    presetName: PresetName?,
  ) {
    self.id = id
    self.form = form
    self.title = title
    self.subtitle = subtitle
    self.detail = detail
    self.icon = icon
    self.fill = fill
    self.outline = outline
    self.cornerRadius = cornerRadius
    self.badge = badge
    self.isCrossedOut = isCrossedOut
    self.container = container
    self.position = position
    self.size = size
    self.presetName = presetName
  }
}
