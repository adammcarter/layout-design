/// Whether a picture is drawn for a light canvas or a dark one.
public enum MermaidAppearance: Sendable, CaseIterable {
  /// Dark text and lines, for a light canvas.
  case light
  /// Light text and lines, for a dark canvas.
  case dark
}
