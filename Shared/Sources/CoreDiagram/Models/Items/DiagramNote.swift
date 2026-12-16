/// A note in a diagram, free or pinned to an item.
public struct DiagramNote: Equatable, Hashable, Sendable {
  /// The note's identifier.
  public var id: ItemIdentifier

  /// The note's text; empty means none.
  public var text: String

  /// The item the note is pinned to, if any.
  public var pinnedTo: ItemIdentifier?

  /// Where the note sits; none means it waits for auto-layout.
  public var position: DiagramPosition?

  /// Creates a value from every one of its fields.
  public init(
    id: ItemIdentifier,
    text: String,
    pinnedTo: ItemIdentifier?,
    position: DiagramPosition?,
  ) {
    self.id = id
    self.text = text
    self.pinnedTo = pinnedTo
    self.position = position
  }
}
