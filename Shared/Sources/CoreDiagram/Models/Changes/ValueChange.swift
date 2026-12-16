/// A value that differs between two diagrams: what it was and what it is now.
public struct ValueChange<Value: Equatable & Sendable>: Equatable, Sendable {
  /// The value in the earlier diagram.
  public let before: Value

  /// The value in the later diagram.
  public let after: Value
}
