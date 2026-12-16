import CoreDiagram

extension FlowDirection {
  /// How the file spells the flow direction.
  var fileWord: String {
    switch self {
    case .down:
      "down"
    case .right:
      "right"
    }
  }

  /// The flow direction the file word stands for, or nil for a word the format does not know.
  init?(fileWord: String) {
    switch fileWord {
    case "down":
      self = .down
    case "right":
      self = .right
    default:
      return nil
    }
  }
}
