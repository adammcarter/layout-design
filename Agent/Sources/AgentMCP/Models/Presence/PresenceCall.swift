import AgentPresence
import CoreDiagram
import Foundation
import MCP

/// What a tool call means to the presence notes, read from its name and arguments alone,
/// before it runs: the diagram file it names, if any, and the item ids it names or makes.
struct PresenceCall: Equatable, Sendable {
  /// What the call does that the notes tell.
  enum Effect: Equatable, Sendable {
    /// open_diagram: the diagram joins the open ones once the call succeeds.
    case opening(URL)
    /// close_diagram: the diagram leaves the open ones once the call succeeds.
    case closing(URL)
    /// Any other call naming a diagram: the agent works on it while the call runs.
    case working(URL)
    /// A call naming no diagram, such as list_diagrams.
    case none
  }

  /// The keys whose string values, at any depth, are item ids.
  private static let identifierKeys: Set = ["id", "ids", "from", "to", "focus", "parent", "about"]

  /// The tool's name.
  let tool: String

  /// What the call does that the notes tell.
  let effect: Effect

  /// The item ids the call names, and the ids its new boxes and arrows take when it gives
  /// none: a box's name made into an id, an arrow's ends joined. A clash numbers a new id
  /// in the diagram, which this cannot know.
  let items: [String]

  init(
    tool: String,
    arguments: [String: Value]?,
    project: ProjectEnvironment,
  ) {
    self.tool = tool
    let given = arguments ?? [:]
    guard case let .string(text)? = given["diagram"],
          let name = try? DiagramName(validating: text)
    else {
      effect = .none
      items = []
      return
    }

    let file = project.fileURL(for: name)
    effect = switch tool {
    case AgentToolName.openDiagram.rawValue:
      .opening(file)
    case NewsToolName.closeDiagram.rawValue:
      .closing(file)
    default:
      .working(file)
    }
    items = Self.unique(Self.identifiers(in: given))
  }

  private static func identifiers(in object: [String: Value]) -> [String] {
    var found: [String] = []
    for (key, value) in object.sorted(by: { $0.key < $1.key }) {
      found += identifiers(key: key, value)
    }
    if object["id"] == nil {
      found += madeIdentifier(object)
    }
    return found
  }

  private static func identifiers(
    key: String,
    _ value: Value,
  ) -> [String] {
    switch value {
    case let .string(text):
      identifierKeys.contains(key) ? [text] : []
    case let .array(values):
      values.flatMap { element in
        identifiers(key: key, element)
      }
    case let .object(object):
      identifiers(in: object)
    default:
      []
    }
  }

  /// The id a new box or arrow without one takes in a diagram where it is free.
  private static func madeIdentifier(_ object: [String: Value]) -> [String] {
    let empty = Diagram(title: "", direction: .down)
    if case let .string(from)? = object["from"],
       case let .string(to)? = object["to"],
       let start = try? ItemIdentifier(validating: from),
       let end = try? ItemIdentifier(validating: to)
    {
      return [empty.newConnectorIdentifier(from: start, to: end).rawValue]
    }
    if case let .string(name)? = object["name"] {
      return [empty.newShapeIdentifier(titled: name).rawValue]
    }
    return []
  }

  private static func unique(_ identifiers: [String]) -> [String] {
    var seen = Set<String>()
    return identifiers.filter { identifier in
      seen.insert(identifier).inserted
    }
  }
}
