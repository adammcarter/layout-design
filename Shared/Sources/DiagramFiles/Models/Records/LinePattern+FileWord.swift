import CoreDiagram

extension LinePattern {
  /// How the file spells the line pattern.
  var fileWord: String {
    switch self {
    case .solid:
      "solid"
    case .dashed:
      "dashed"
    case .dotted:
      "dotted"
    }
  }

  /// The line pattern the file word stands for, or nil for a word the format does not know.
  init?(fileWord: String) {
    switch fileWord {
    case "solid":
      self = .solid
    case "dashed":
      self = .dashed
    case "dotted":
      self = .dotted
    default:
      return nil
    }
  }
}
