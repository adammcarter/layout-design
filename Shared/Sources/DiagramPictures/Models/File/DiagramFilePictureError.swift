import DiagramFiles

/// Why a diagram file gave no picture.
public enum DiagramFilePictureError: Error, Equatable, Sendable {
  /// The file could not be read as a diagram; it carries the reason.
  case unreadable(DiagramFileError)

  /// The diagram was read but no picture could be made at the size asked.
  case notDrawn
}
