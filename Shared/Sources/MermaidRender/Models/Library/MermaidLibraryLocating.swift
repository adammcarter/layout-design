/// Finds the bundled Mermaid library, or says it is missing. Never traps.
protocol MermaidLibraryLocating: Sendable {
  func loadResources() throws(MermaidRenderError) -> MermaidResources
}
