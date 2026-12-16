import CoreDiagram

/// What Ungroup saves: the batch, in one call, and what is selected once it is saved.
public struct Ungrouping: Equatable, Sendable {
  /// The batch that removes the groups, then the pins for everything else with no saved place.
  public let edits: [DiagramEdit]

  /// The shapes the removed groups held, which are selected once the batch is saved.
  public let selection: Set<ItemIdentifier>

  /// Creates a value from every one of its fields.
  public init(
    edits: [DiagramEdit],
    selection: Set<ItemIdentifier>,
  ) {
    self.edits = edits
    self.selection = selection
  }
}
