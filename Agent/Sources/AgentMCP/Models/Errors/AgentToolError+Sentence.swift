import DiagramFiles

extension AgentToolError {
  /// What went wrong and how to fix it, for the agent to read.
  var sentence: String {
    switch self {
    case let .invalidDiagramName(name):
      """
      "\(ShownText.excerpt(name))" is not a diagram name. A name is a short slug of lowercase \
      letters, digits and hyphens, such as checkout-flow, with no slash and no dot: send the \
      name alone, not a path or a file name.
      """
    case let .cannotMakeFolder(path, reason):
      """
      The tool could not make the folder \(path) for the diagram: \(reason). Nothing was \
      made; ask the person to check that folder, then try again.
      """
    case let .cannotListFolder(path, reason):
      """
      The tool could not list the folder \(path): \(reason). Ask the person to check that \
      folder, then try again.
      """
    case let .fileAccess(diagram, error):
      Self.sentence(for: error, diagram: diagram)
    case let .editRefused(error):
      "Refused, and nothing changed: \(error.sentence)"
    case let .nodeRefused(refusal):
      "Refused, and nothing changed: \(refusal.sentence)"
    case let .edgeRefused(refusal):
      "Refused, and nothing changed: \(refusal.sentence)"
    case let .itemRefused(refusal):
      "Refused, and nothing changed: \(refusal.sentence)"
    case let .unseenEdits(diagram):
      """
      Refused, and nothing changed: the person has changed \(diagram) since you last looked. \
      Call get_changes (or get_diagram) to see what they changed, then send set_diagram again.
      """
    case let .notOpened(diagram):
      """
      You have not opened \(diagram) in this session, so there is nothing to compare it with. \
      Open it with open_diagram first; the person's edits are told from then on.
      """
    case let .closed(diagram):
      """
      You closed \(diagram); call open_diagram to open it again and hear what the person \
      changed.
      """
    case let .pictureNotDrawn(diagram):
      """
      The picture of \(diagram) could not be drawn. Read the diagram with get_diagram \
      instead.
      """
    case let .pictureTooLarge(diagram, bytes):
      """
      The picture of \(diagram) is \(bytes) bytes, more than the 4,000,000 an answer may \
      carry. Ask for part of it: send focus with the ids of a few boxes or groups.
      """
    case let .mermaidRefused(error):
      "Refused, and nothing was written: \(error.sentence)"
    case let .pictureTooManyPixels(diagram):
      """
      \(diagram) is too large to picture whole: drawn small enough to send, its words could \
      not be read. Ask for the part you want: send focus with the ids of a few boxes or groups.
      """
    }
  }

  private static func sentence(
    for error: DiagramFileAccessError,
    diagram: String,
  ) -> String {
    switch error {
    case .noSuchFile:
      """
      There is no diagram named \(diagram) in this project. Open it first with \
      open_diagram, which makes it when it is new.
      """
    case let .unreadable(reason):
      """
      The diagram \(diagram) could not be read: \(reason). Ask the person to check the \
      file, then try again.
      """
    case let .notADiagram(fileError):
      """
      The file for \(diagram) is not a diagram this version reads: \(fileError.sentence) \
      Use another name, or ask the person to fix or move the file.
      """
    case let .cannotWrite(reason):
      """
      The diagram \(diagram) could not be saved: \(reason). Nothing changed; ask the \
      person to check the file, then try again.
      """
    case let .changeFailed(error):
      "The change to \(diagram) failed, and nothing changed: \(error)."
    case .timedOut:
      """
      The app that has the diagram \(diagram) open did not answer; close any open sheet in \
      it and try again.
      """
    }
  }
}
