import CoreDiagram
import CoreGeometry

/// One shape as the drawing layer draws it: plain numbers, worked out from the diagram.
public struct SceneShape: Equatable, Hashable, Sendable {
  /// The shape's identifier in the diagram.
  public var id: ItemIdentifier

  /// The outline the shape is drawn with.
  public var form: ShapeForm

  /// Where the shape is drawn.
  public var frame: Rect

  /// How rounded the corners are.
  public var cornerRadius: Double

  /// The colour inside the shape, as stored; none when the diagram saves none.
  public var fill: DiagramColor?

  /// The outline as it is drawn, which the drawing rules may differ from the stored one.
  public var outline: DiagramStroke

  /// Whether an opaque canvas-coloured base is painted under the fill, so nothing behind
  /// shows through.
  public var hasBase: Bool

  /// The icon, if the shape shows one.
  public var icon: SceneIcon?

  /// The lines of text, in drawing order.
  public var texts: [SceneText]

  /// The badge, if the shape has one.
  public var badge: SceneBadge?

  /// Whether the shape is selected, which the canvas shows with a ring round it. False
  /// unless the scene is marked with `DiagramScene.selecting(_:)`.
  public var isSelected: Bool

  /// Whether the shape can be given a size by its handles: every shape but a frame that wraps
  /// what it holds and a text shape, which takes its size from its words.
  public var isResizable: Bool

  /// Creates a value from every one of its fields; a shape is not selected unless it says so,
  /// and can be resized unless it says not.
  public init(
    id: ItemIdentifier,
    form: ShapeForm,
    frame: Rect,
    cornerRadius: Double,
    fill: DiagramColor?,
    outline: DiagramStroke,
    hasBase: Bool,
    icon: SceneIcon?,
    texts: [SceneText],
    badge: SceneBadge?,
    isSelected: Bool = false,
    isResizable: Bool = true,
  ) {
    self.id = id
    self.form = form
    self.frame = frame
    self.cornerRadius = cornerRadius
    self.fill = fill
    self.outline = outline
    self.hasBase = hasBase
    self.icon = icon
    self.texts = texts
    self.badge = badge
    self.isSelected = isSelected
    self.isResizable = isResizable
  }
}
