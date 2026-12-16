/// The tool that adds or replaces a Mermaid block, by the name an agent calls; served after
/// the drawing tools.
enum MermaidToolName: String, CaseIterable, Sendable {
  case setMermaid = "set_mermaid"
}
