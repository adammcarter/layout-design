import CoreDiagram
import DiagramFiles
import MermaidRender

/// Why a tool that ran could not do what it was asked. Each case has a sentence that names the
/// fix (`sentence`), and a tool answers with it as an error result, never as a protocol error.
enum AgentToolError: Error {
  /// The diagram's name is not a plain slug; it carries the name as given.
  case invalidDiagramName(String)

  /// The project's diagrams folder could not be made; it carries the folder and the reason.
  case cannotMakeFolder(
    path: String,
    reason: String,
  )

  /// The project's diagrams folder could not be listed; it carries the folder and the reason.
  case cannotListFolder(
    path: String,
    reason: String,
  )

  /// The diagram's file could not be read or updated; it carries the diagram's name.
  case fileAccess(
    diagram: String,
    DiagramFileAccessError,
  )

  /// The core refused the edit; it carries the rule and the ids.
  case editRefused(DiagramError)

  /// One of the nodes asked for something its kind does not take.
  case nodeRefused(NodeRefusal)

  /// One of the arrows asked for something its kind does not take.
  case edgeRefused(EdgeRefusal)

  /// An id names no item, or one of another sort, or a note has no words.
  case itemRefused(ItemRefusal)

  /// A rewrite was refused because the person has edits this reader has not seen; it carries
  /// the diagram's name.
  case unseenEdits(diagram: String)

  /// The diagram has no seen copy, so there is nothing to compare it with; it carries the
  /// diagram's name.
  case notOpened(diagram: String)

  /// The agent closed the diagram since it opened it; it carries the diagram's name.
  case closed(diagram: String)

  /// The picture of the diagram could not be drawn; it carries the diagram's name.
  case pictureNotDrawn(diagram: String)

  /// The picture is too large to send; it carries the diagram's name and the picture's size.
  case pictureTooLarge(
    diagram: String,
    bytes: Int,
  )

  /// The picture has too many pixels to send even drawn as small as words can be read; it
  /// carries the diagram's name.
  case pictureTooManyPixels(diagram: String)

  /// Mermaid did not draw the text set_mermaid was given, so nothing was written; it carries
  /// why.
  case mermaidRefused(MermaidRenderError)

  /// The error an update of the diagram's file gave, with a refusal from inside the change
  /// taken out of it.
  init(
    diagram: DiagramName,
    access: DiagramFileAccessError,
  ) {
    switch access {
    case let .changeFailed(error as DiagramError):
      self = .editRefused(error)
    case let .changeFailed(error as NodeRefusal):
      self = .nodeRefused(error)
    case let .changeFailed(error as EdgeRefusal):
      self = .edgeRefused(error)
    case let .changeFailed(error as ItemRefusal):
      self = .itemRefused(error)
    case .changeFailed(is UnseenEdits):
      self = .unseenEdits(diagram: diagram.rawValue)
    default:
      self = .fileAccess(diagram: diagram.rawValue, access)
    }
  }
}
