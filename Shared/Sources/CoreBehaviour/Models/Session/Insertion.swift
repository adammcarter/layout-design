import CoreDiagram

/// What an insert saves: the batch, in one call, and the item it adds.
public struct Insertion: Equatable, Sendable {
  /// The batch that adds the item, then the pins for everything else with no saved place.
  public let edits: [DiagramEdit]

  /// The item the batch adds.
  public let item: ItemIdentifier

  /// Creates a value from every one of its fields.
  public init(
    edits: [DiagramEdit],
    item: ItemIdentifier,
  ) {
    self.edits = edits
    self.item = item
  }
}
