import MermaidRender

/// A renderer made only when the first text is drawn, and then kept. The real renderer starts
/// a web view, so a server that never draws a Mermaid block never starts one.
@MainActor
final class LazyMermaidRenderer: MermaidRendering {
  private let make: @MainActor () -> any MermaidRendering
  private var made: (any MermaidRendering)?

  /// A renderer that makes the one it draws with on the first render.
  nonisolated init(make: @escaping @MainActor () -> any MermaidRendering) {
    self.make = make
  }

  func render(
    _ source: String,
    appearance: MermaidAppearance,
  ) async throws(MermaidRenderError) -> MermaidPicture {
    let renderer = made ?? make()
    made = renderer
    return try await renderer.render(source, appearance: appearance)
  }
}
