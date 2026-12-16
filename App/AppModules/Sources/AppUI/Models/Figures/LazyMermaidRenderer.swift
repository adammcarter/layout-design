import MermaidRender

/// The app's Mermaid renderer: the real one, made the first time a picture is asked for, so a
/// diagram with no Mermaid figure never starts one.
@MainActor
final class LazyMermaidRenderer: MermaidRendering {
  private var renderer: MermaidRenderer?

  /// Whether the real renderer has been made.
  var isStarted: Bool {
    renderer != nil
  }

  /// A renderer that makes the real one when first asked.
  nonisolated init() {}

  func render(
    _ source: String,
    appearance: MermaidAppearance,
  ) async throws(MermaidRenderError) -> MermaidPicture {
    let renderer = renderer ?? MermaidRenderer()
    self.renderer = renderer
    return try await renderer.render(source, appearance: appearance)
  }
}
