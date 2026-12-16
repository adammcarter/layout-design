import CoreDiagram
import CorePresets
import MCP

/// One item add_nodes was asked for, in the agent's words, checked against the rules a schema
/// cannot say. The name is the shape's title, the tech its subtitle (which the canvas draws
/// under the title), and the description its detail.
struct NodeRequest: Equatable {
  /// The kinds that say nothing about what a thing is: no tech, and a colour of their own.
  static let plainShapes: Set<ShapePreset> = [.rectangle, .rounded, .ellipse, .diamond, .text]

  let identifier: String?
  let preset: ShapePreset
  let name: String
  let tech: String
  let details: String
  let parent: String?
  let status: BadgePreset?
  let color: ColorName?

  init(_ fields: [String: Value]) throws(NodeRefusal) {
    identifier = fields["id"]?.stringValue
    name = fields["name"]?.stringValue ?? ""
    tech = fields["tech"]?.stringValue ?? ""
    details = fields["description"]?.stringValue ?? ""
    parent = fields["parent"]?.stringValue

    do throws(PresetError) {
      preset = try ShapePreset(word: fields["kind"]?.stringValue ?? "")
      status = try fields["status"]?.stringValue.flatMap(StatusWord.badge(for:))
      color = try fields["color"]?.stringValue.map(ColorName.init(word:))
    } catch {
      throw .unknownWord(error)
    }

    try checkWords()
  }

  /// The id the node gets in the diagram: the one given, or one made from its name that is
  /// free in the diagram.
  func identifier(in diagram: Diagram) throws(DiagramError) -> ItemIdentifier {
    guard let identifier else {
      return diagram.newShapeIdentifier(titled: name)
    }

    return try ItemIdentifier(validating: identifier)
  }

  /// The shape the node stands for, in its kind's look, with its status and colour.
  func makeShape(id: ItemIdentifier) throws(DiagramError) -> DiagramShape {
    var container: ItemIdentifier?
    if let parent {
      container = try ItemIdentifier(validating: parent)
    }

    var shape = preset.makeShape(
      id: id,
      title: name,
      subtitle: tech,
      detail: details,
      container: container,
    )
    StatusWord.apply(status, to: &shape)
    color?.apply(to: &shape)
    return shape
  }

  private func checkWords() throws(NodeRefusal) {
    if Self.plainShapes.contains(preset) {
      guard tech.isEmpty else {
        throw .techOnPlainShape(name: name, kind: preset.word)
      }
    } else {
      guard color == nil else {
        throw .colorOnBox(name: name, kind: preset.word)
      }
    }
  }
}
