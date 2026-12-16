import CoreDiagram

extension ConnectorHead {
  /// How the file spells the connector head.
  var fileWord: String {
    switch self {
    case .filled:
      "filled"
    case .open:
      "open"
    }
  }

  /// The connector head the file word stands for, or nil for a word the format does not know.
  init?(fileWord: String) {
    switch fileWord {
    case "filled":
      self = .filled
    case "open":
      self = .open
    default:
      return nil
    }
  }
}
