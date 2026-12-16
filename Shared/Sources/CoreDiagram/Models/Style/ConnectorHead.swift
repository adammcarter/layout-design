/// The arrowhead at one end of a connector; an end with no head has none.
public enum ConnectorHead: Equatable, Hashable, Sendable {
  /// A filled arrowhead.
  case filled

  /// An open arrowhead.
  case open
}
