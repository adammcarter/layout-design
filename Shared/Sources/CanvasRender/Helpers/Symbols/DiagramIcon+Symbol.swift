import CoreDiagram

public extension DiagramIcon {
  /// The SF Symbol drawn for the icon.
  var symbolName: String {
    switch self {
    case .person:
      "person"
    case .window:
      "macwindow"
    case .hexagon:
      "hexagon"
    case .cylinder:
      "cylinder"
    case .tray:
      "tray.2"
    case .cloud:
      "cloud"
    case .puzzle:
      "puzzlepiece.extension"
    }
  }
}
