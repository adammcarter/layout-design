import CoreDiagram

extension DiagramIcon {
  /// How the file spells the icon.
  var fileWord: String {
    switch self {
    case .person:
      "person"
    case .window:
      "window"
    case .hexagon:
      "hexagon"
    case .cylinder:
      "cylinder"
    case .tray:
      "tray"
    case .cloud:
      "cloud"
    case .puzzle:
      "puzzle"
    }
  }

  /// The icon the file word stands for, or nil for a word the format does not know.
  init?(fileWord: String) {
    switch fileWord {
    case "person":
      self = .person
    case "window":
      self = .window
    case "hexagon":
      self = .hexagon
    case "cylinder":
      self = .cylinder
    case "tray":
      self = .tray
    case "cloud":
      self = .cloud
    case "puzzle":
      self = .puzzle
    default:
      return nil
    }
  }
}
