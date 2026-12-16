import CoreDiagram

/// The system tint colours the presets are drawn from, read from the system's light
/// appearance on 2026-12-07.
enum Tint {
  case pink
  case blue
  case teal
  case green
  case orange
  case gray
  case purple
  case yellow
  case red

  /// The tint at the given opacity.
  func color(opacity: Double) -> DiagramColor {
    switch self {
    case .pink:
      Palette.color(red: 255, green: 45, blue: 85, opacity: opacity)
    case .blue:
      Palette.color(red: 0, green: 136, blue: 255, opacity: opacity)
    case .teal:
      Palette.color(red: 0, green: 195, blue: 208, opacity: opacity)
    case .green:
      Palette.color(red: 52, green: 199, blue: 89, opacity: opacity)
    case .orange:
      Palette.color(red: 255, green: 141, blue: 40, opacity: opacity)
    case .gray:
      // The drawing layer repeats these numbers for a plain shape that saves no colour.
      Palette.color(red: 142, green: 142, blue: 147, opacity: opacity)
    case .purple:
      Palette.color(red: 203, green: 48, blue: 224, opacity: opacity)
    case .yellow:
      Palette.color(red: 255, green: 204, blue: 0, opacity: opacity)
    case .red:
      Palette.color(red: 255, green: 56, blue: 60, opacity: opacity)
    }
  }
}
