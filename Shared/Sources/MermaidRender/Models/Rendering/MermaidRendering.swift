/// Turns Mermaid text into a finished vector picture.
public protocol MermaidRendering: Sendable {
  /// Draws `source` in the given appearance, or says why it cannot.
  func render(
    _ source: String,
    appearance: MermaidAppearance,
  ) async throws(MermaidRenderError) -> MermaidPicture
}
