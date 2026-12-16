import CoreDiagram
import CorePresets
import MermaidRender

extension AgentToolRunner {
  /// What Mermaid makes of the text, drawn for a light canvas. A picture, Mermaid's refusal of a
  /// text, a text that takes too long to draw and one that draws too large are kept (within the
  /// cache's bounds), so a text is drawn once; a failure that may pass (a missing library, a
  /// broken web view, a cancelled call, drawing paused after repeated time-outs) is tried again
  /// next time.
  func renderMermaid(_ source: String) async -> Result<MermaidPicture, MermaidRenderError> {
    if let kept = renderedMermaid.answer(for: source) {
      return kept
    }

    let result: Result<MermaidPicture, MermaidRenderError>
    do throws(MermaidRenderError) {
      result = try await .success(renderer.render(source, appearance: .light))
    } catch {
      result = .failure(error)
    }

    switch result {
    case .success, .failure(.cannotDraw), .failure(.timedOut), .failure(.tooLarge):
      renderedMermaid.keep(result, for: source)
    case .failure:
      break
    }
    return result
  }

  /// What a block of this text shows: the drawing, or Mermaid's sentence for why there is none.
  func mermaidPicture(of source: String) async -> BlockPicture {
    await Self.blockPicture(renderMermaid(source))
  }

  /// What a block shows for an answer kept for its text, or nil when none is kept.
  func keptMermaidPicture(of source: String) -> BlockPicture? {
    renderedMermaid.answer(for: source).map(Self.blockPicture)
  }

  private static func blockPicture(_ result: Result<MermaidPicture, MermaidRenderError>)
    -> BlockPicture
  {
    switch result {
    case let .success(picture):
      .drawn(pdf: picture.pdf)
    case let .failure(error):
      .failed(error.errorDescription ?? "Mermaid could not draw this.")
    }
  }

  /// The picture each figure's card shows, by its id: a Mermaid block as drawn from its text,
  /// none when its text was not drawn; a figure in another notation, a sentence saying it is
  /// not drawn here.
  static func blockPictures(
    of diagram: Diagram,
    drawn: [String: BlockPicture],
  ) -> [ItemIdentifier: BlockPicture] {
    var pictures: [ItemIdentifier: BlockPicture] = [:]
    for figure in diagram.figures {
      if FigurePreset(describing: figure) == .mermaid {
        pictures[figure.id] = drawn[figure.source]
      } else {
        pictures[figure.id] = .failed("""
        This block is written in \(figure.notation.rawValue), which is not drawn here.
        """)
      }
    }
    return pictures
  }
}
