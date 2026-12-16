import MermaidRender

extension MermaidRenderError {
  /// Why Mermaid did not draw a text set_mermaid was given, and what to do about it, to follow
  /// "Refused, and nothing was written:".
  var sentence: String {
    switch self {
    case .blank:
      """
      the Mermaid text is empty. Send the block's Mermaid text as source, such as \
      sequenceDiagram followed by its lines.
      """
    case let .tooLong(limit):
      """
      the Mermaid text is longer than \(limit) characters. Say less in one block, or split \
      it into smaller blocks.
      """
    case let .cannotDraw(message):
      """
      Mermaid cannot draw this text, so fix the text and send set_mermaid again. Mermaid's \
      message: \(message)
      """
    case .libraryMissing:
      """
      the tool's Mermaid library is missing from its install (the folder \
      Shared_MermaidRender.bundle beside the canvas program). Ask the person to reinstall the \
      canvas plugin; every other tool still works.
      """
    case .timedOut:
      """
      Mermaid takes too long to draw this text (over 15 seconds), so it is not drawn. \
      Simplify it: fewer items and lines, and no front matter or settings it does not need.
      """
    case let .webViewFailed(reason):
      """
      the web view that draws Mermaid did not work (\(reason)); send it again, and if it \
      fails again, ask the person to restart the session.
      """
    case .tooLarge:
      """
      Mermaid drew a picture too large to show. Draw less in one block, or split it into \
      smaller blocks.
      """
    case .cancelled:
      "the drawing was stopped before it finished; send it again."
    case .paused:
      """
      Mermaid drawing is paused for a few minutes because several texts in a row took too long \
      to draw, so this text was not tried. Send it again in a few minutes, and simplify any \
      block that takes long to draw.
      """
    }
  }
}
