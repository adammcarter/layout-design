import CoreDiagram
import CorePresets

extension AgentToolRunner {
  /// How long one get_picture call may spend starting to draw Mermaid blocks. A block is
  /// started only within it, and the one drawing when it ends finishes, within the renderer's
  /// own deadline.
  static let drawingBudget = Duration.seconds(20)

  /// What a block not drawn for want of time shows.
  static let notDrawnSentence = "Not drawn: this picture ran out of time."

  /// The most bytes a picture may have and still be sent.
  static let pictureByteLimit = 4_000_000

  /// get_picture: a PNG of the diagram as saved now, the whole of it or the part round the
  /// boxes, groups and Mermaid blocks in focus, at the scale `PictureScale` chooses for its
  /// size, with one line saying what it shows, its size and, when it was drawn small, that it
  /// was, then what the person changed since this reader last saw it, in a block of its own;
  /// this reader has now seen it. An empty diagram answers with a sentence and no picture.
  ///
  /// Mermaid draws each block's text first, a kept answer at no cost, and a new text only within
  /// `drawingBudget`; a block not started by then is painted as not drawn, and the answer says
  /// how many. Another call may write while this one waits, so the diagram is read again after
  /// the drawing, and the picture and the news come from that read, with no wait between them.
  func getPicture(_ arguments: ToolArguments) async throws(AgentToolError) -> ToolReply {
    let name = try DiagramName(validating: arguments.string("diagram") ?? "")
    let start = elapsed()
    var drawn: [String: BlockPicture] = [:]
    var outOfTime: Set<String> = []
    var diagram = try readDiagram(named: name)
    for _ in 0 ..< Self.drawingRounds {
      let missing = diagram.figures.filter { figure in
        FigurePreset(describing: figure) == .mermaid && drawn[figure.source] == nil
          && !outOfTime.contains(figure.source)
      }
      guard !missing.isEmpty else {
        break
      }

      for figure in missing where drawn[figure.source] == nil {
        if let kept = keptMermaidPicture(of: figure.source) {
          drawn[figure.source] = kept
        } else if elapsed() - start < Self.drawingBudget {
          drawn[figure.source] = await mermaidPicture(of: figure.source)
        } else {
          outOfTime.insert(figure.source)
        }
      }
      diagram = try readDiagram(named: name)
    }

    for source in outOfTime {
      drawn[source] = .failed(Self.notDrawnSentence)
    }
    let notDrawn = diagram.figures.count(where: { figure in
      FigurePreset(describing: figure) == .mermaid && outOfTime.contains(figure.source)
    })
    return try picture(
      of: diagram,
      named: name,
      focus: arguments.strings("focus"),
      pictures: Self.blockPictures(of: diagram, drawn: drawn),
      notDrawn: notDrawn,
    )
  }

  /// How many times the texts are drawn and the diagram read again before it is pictured with
  /// what was drawn; a block added after the last round is pictured as pending.
  private static let drawingRounds = 3

  /// The picture of the diagram as read, and what the person changed in it; nothing here waits.
  private func picture(
    of diagram: Diagram,
    named name: DiagramName,
    focus asked: [String],
    pictures: [ItemIdentifier: BlockPicture],
    notDrawn: Int,
  ) throws(AgentToolError) -> ToolReply {
    guard !diagram.shapes.isEmpty || !diagram.connectors.isEmpty || !diagram.notes.isEmpty
      || !diagram.figures.isEmpty
    else {
      markRead(diagram, named: name)
      return ToolReply(text: "\(name.rawValue) is empty: there is nothing to picture yet.")
    }

    let focus = try Self.focus(asked, in: diagram)
    guard
      let points = picturer.pointSize(of: diagram, focus: focus.map(\.items)),
      let chosen = PictureScale.choose(width: points.width, height: points.height)
    else {
      throw .pictureNotDrawn(diagram: name.rawValue)
    }
    guard case let .drawn(scale) = chosen else {
      throw .pictureTooManyPixels(diagram: name.rawValue)
    }
    guard
      let picture = picturer.picture(
        of: diagram,
        focus: focus.map(\.items),
        scale: scale,
        pictures: pictures,
      )
    else {
      throw .pictureNotDrawn(diagram: name.rawValue)
    }
    guard picture.png.count <= Self.pictureByteLimit else {
      throw .pictureTooLarge(diagram: name.rawValue, bytes: picture.png.count)
    }

    markRead(diagram, named: name)
    let shown = focus.map { focus in
      "Part of \(name.rawValue) round \(focus.names.joined(separator: ", "))"
    } ?? "The whole of \(name.rawValue)"
    let small = scale < PictureScale.finest
      ? " Drawn small to fit; ask with focus for detail."
      : ""
    let outOfTime = Self.notDrawnLine(notDrawn)
    return ToolReply(
      text: "\(shown), \(picture.width) by \(picture.height) pixels.\(small)\(outOfTime)",
      png: picture.png,
    )
  }

  /// What the answer adds when blocks were not drawn for want of time, or nothing.
  private static func notDrawnLine(_ count: Int) -> String {
    switch count {
    case 0:
      ""
    case 1:
      " 1 Mermaid block was not drawn: this picture ran out of time; ask again to draw it."
    default:
      """
       \(count) Mermaid blocks were not drawn: this picture ran out of time; ask again to \
      draw them.
      """
    }
  }

  /// The shapes and figures the ids name, each once, in the order asked; nil when no id is
  /// asked. An id that names nothing, or names a note or an arrow, is refused.
  private static func focus(
    _ asked: [String],
    in diagram: Diagram,
  ) throws(AgentToolError) -> (names: [String], items: Set<ItemIdentifier>)? {
    guard !asked.isEmpty else {
      return nil
    }

    var names: [String] = []
    for identifier in asked where !names.contains(identifier) {
      names.append(identifier)
    }

    let unknown = names.filter { identifier in
      !ItemLookup.contains(identifier, in: diagram)
    }
    guard unknown.isEmpty else {
      throw .itemRefused(.notInDiagram(unknown))
    }

    var items: Set<ItemIdentifier> = []
    for identifier in names {
      if let shape = diagram.shapes.first(where: { $0.id.rawValue == identifier }) {
        items.insert(shape.id)
      } else if let figure = diagram.figures.first(where: { $0.id.rawValue == identifier }) {
        items.insert(figure.id)
      } else {
        let sort: ItemRefusal.ItemSort = diagram.connectors
          .contains { $0.id.rawValue == identifier } ? .arrow : .note
        throw .itemRefused(.notFocusable(identifier, isA: sort))
      }
    }
    return (names, items)
  }
}
