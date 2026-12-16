import CoreDiagram

extension ShapeForm {
  /// How the file spells the shape form.
  var fileWord: String {
    switch self {
    case .rectangle:
      "rectangle"
    case .ellipse:
      "ellipse"
    case .diamond:
      "diamond"
    case .frame:
      "frame"
    case .textOnly:
      "textOnly"
    }
  }

  /// The shape form the file word stands for, or nil for a word the format does not know.
  init?(fileWord: String) {
    switch fileWord {
    case "rectangle":
      self = .rectangle
    case "ellipse":
      self = .ellipse
    case "diamond":
      self = .diamond
    case "frame":
      self = .frame
    case "textOnly":
      self = .textOnly
    default:
      return nil
    }
  }
}
