import CoreDiagram
import CorePresets
import MCP

/// The fields update_node was given for one item, in the agent's words. A field left out keeps
/// its value, and the item keeps its id, its saved place and its size.
struct NodeChange: Equatable {
  let identifier: String
  let preset: ShapePreset?
  let name: String?
  let tech: String?
  let details: String?

  /// The new group: nil when not given, `.some(nil)` to take the item out of its group.
  let parent: ItemIdentifier??

  /// The new badge: nil when not given, `.some(nil)` for existing, which is none.
  let status: BadgePreset??
  let color: ColorName?

  init(_ arguments: ToolArguments) throws(AgentToolError) {
    identifier = arguments.string("id") ?? ""
    name = arguments.string("name")
    tech = arguments.string("tech")
    details = arguments.string("description")

    do throws(PresetError) {
      preset = try arguments.string("kind").map(ShapePreset.init(word:))
      status = try arguments.string("status").map(StatusWord.badge(for:))
      color = try arguments.string("color").map(ColorName.init(word:))
    } catch {
      throw .nodeRefused(.unknownWord(error))
    }

    parent = try Self.parent(arguments.values["parent"])
  }

  /// The item with the change made, checked against what its kind takes.
  func apply(to original: DiagramShape) throws(NodeRefusal) -> DiagramShape {
    var shape = original
    let color = color ?? ColorName(describing: original)
    if let preset, preset != DiagramReadout.preset(of: original) {
      preset.apply(to: &shape)
    }

    if let name {
      shape.title = name
    }
    if let tech {
      shape.subtitle = tech
    }
    if let details {
      shape.detail = details
    }
    if let parent {
      shape.container = parent
    }
    if let status {
      StatusWord.apply(status, to: &shape)
    }

    let kind = DiagramReadout.preset(of: shape)
    if NodeRequest.plainShapes.contains(kind) {
      color?.apply(to: &shape)
      guard shape.subtitle.isEmpty || !isTechChecked else {
        throw .techOnPlainShape(name: shape.title, kind: kind.word)
      }
    } else if self.color != nil {
      throw .colorOnBox(name: shape.title, kind: kind.word)
    }
    return shape
  }

  /// Whether the call touches what decides if a tech is allowed: the kind or the tech. A call
  /// that touches neither leaves a tech the item already has alone.
  private var isTechChecked: Bool {
    preset != nil || tech != nil
  }

  /// The parent as given: absent, null or empty for none, or a group's id.
  private static func parent(_ value: Value?) throws(AgentToolError) -> ItemIdentifier?? {
    guard let value else {
      return nil
    }
    guard let text = value.stringValue, !text.isEmpty else {
      return .some(nil)
    }

    do throws(DiagramError) {
      return try ItemIdentifier(validating: text)
    } catch {
      throw .editRefused(error)
    }
  }
}
