import CoreBehaviour
import CoreGeometry

/// Measures text as 7 points per character on one line, with a fixed height per role.
struct FixedWidthMeasurer: TextMeasuring {
  static let characterWidth = 7.0

  static func height(of role: TextRole) -> Double {
    switch role {
    case .title:
      16
    case .subtitle,
         .frameTitle:
      14
    case .badge:
      11
    case .connectorLabel:
      13
    case .connectorSubtitle:
      12
    case .note:
      15
    }
  }

  func size(
    of text: String,
    role: TextRole,
  ) -> Size {
    Size(
      width: Double(text.count) * Self.characterWidth,
      height: Self.height(of: role),
    )
  }
}
