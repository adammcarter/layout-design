import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CorePresets
import MermaidRender

extension AgentToolRunner {
  /// set_mermaid: draws the text first, and only when Mermaid draws it, adds a Mermaid block
  /// or replaces the one with the id, as one batch from outside a window. A new block has no
  /// place and lands where the layout puts it; a replaced one keeps its place, its place in the
  /// list and, unless given one, its title. Either takes the size its new picture was drawn at.
  /// Text Mermaid cannot draw is refused with Mermaid's message, and nothing is written.
  func setMermaid(_ arguments: ToolArguments) async throws(AgentToolError) -> String {
    let name = try DiagramName(validating: arguments.string("diagram") ?? "")
    let source = arguments.string("source") ?? ""
    let title = arguments.string("title")
    let asked = arguments.string("id")
    if source.allSatisfy(\.isWhitespace) {
      throw .mermaidRefused(.blank)
    }
    if source.utf16.count > MermaidRenderer.maximumSourceLength {
      throw .mermaidRefused(.tooLong(limit: MermaidRenderer.maximumSourceLength))
    }

    let picture: MermaidPicture
    switch await renderMermaid(source) {
    case let .success(drawn):
      picture = drawn
    case let .failure(error):
      throw .mermaidRefused(error)
    }

    let size = MermaidBlockSize.size(width: picture.width, height: picture.height)
    let measurer = measurer
    var made: ItemIdentifier?
    let update = try updateDiagram(named: name, startingFrom: nil) { diagram in
      let edit = try Self.blockEdit(
        replacing: asked,
        source: source,
        title: title,
        size: size,
        in: diagram,
      )
      made = edit.identifier
      return try diagram.applyingFromOutside([edit.edit], measurer: measurer)
    }

    let identifier = made?.rawValue ?? ""
    let width = Int(size.width.rounded())
    let height = Int(size.height.rounded())
    let drawn = "Mermaid drew it, \(width) by \(height) points."
    guard asked != nil else {
      return "Added the Mermaid block \(identifier) to \(name.rawValue). \(drawn)"
    }
    guard update.after != update.before else {
      return "\(identifier) already had that text and title; nothing changed."
    }

    return "Replaced the Mermaid block \(identifier) in \(name.rawValue). \(drawn)"
  }

  /// The edit that adds a new block, or replaces the Mermaid block with the id, and its id.
  private static func blockEdit(
    replacing asked: String?,
    source: String,
    title: String?,
    size: Size,
    in diagram: Diagram,
  ) throws -> (edit: DiagramEdit, identifier: ItemIdentifier) {
    if let asked {
      var block = try ItemLookup.mermaidBlock(asked, in: diagram)
      block.source = source
      block.title = title ?? block.title
      block.size = size
      return (.changeFigure(block), block.id)
    }

    let identifier = diagram.newFigureIdentifier(titled: title ?? "", fallback: "mermaid")
    let block = try DiagramFigure(
      id: identifier,
      title: title ?? "",
      notation: FigurePreset.mermaid.notation(),
      source: source,
      position: nil,
      size: size,
    )
    return (.addFigure(block), identifier)
  }
}
