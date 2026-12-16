import CoreDiagram

/// A diagram's short name, which names its file: a slug such as checkout-flow, never a path.
/// It keeps to the syntax of an item id, so it has no slash, no dot and no "..".
struct DiagramName: Equatable, Sendable {
  let rawValue: String

  init(validating text: String) throws(AgentToolError) {
    guard ItemIdentifier.isWellFormed(text) else {
      throw .invalidDiagramName(text)
    }

    rawValue = text
  }
}
