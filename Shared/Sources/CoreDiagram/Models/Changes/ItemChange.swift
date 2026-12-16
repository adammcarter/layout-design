/// One item that is in both diagrams and differs: both versions, and which parts differ.
public struct ItemChange<Item: Equatable & Sendable>: Equatable, Sendable {
  /// The item in the earlier diagram.
  public let before: Item

  /// The item in the later diagram.
  public let after: Item

  /// Which parts of the item differ; never empty.
  public let parts: ChangedParts
}
