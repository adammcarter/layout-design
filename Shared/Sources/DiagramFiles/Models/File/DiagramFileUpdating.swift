import CoreDiagram
import Foundation

/// Reads the diagram in a file so that an app with the file open saves its unsaved edit first.
public protocol DiagramFileReading {
  /// The diagram in the file at the URL.
  ///
  /// - Throws: The `DiagramFileAccessError` naming why the file could not be read.
  func readDiagram(at url: URL) throws(DiagramFileAccessError) -> Diagram
}

/// Changes the diagram in a file so that nothing can change the file in between, and an app
/// with the file open reloads it.
public protocol DiagramFileUpdating {
  /// Reads the file at the URL, hands its diagram to the change, and writes the diagram the
  /// change gives back, all as one coordinated access.
  ///
  /// When no file is at the URL, the change starts from `start`. Nothing is written when the
  /// change throws or gives back an equal diagram, so an update that changes nothing makes no
  /// new file.
  ///
  /// - Parameters:
  ///   - url: The file to update.
  ///   - start: The diagram a new file starts from; nil refuses a missing file.
  ///   - change: Makes the new diagram from the one read.
  /// - Returns: The diagram before and after the change.
  /// - Throws: The `DiagramFileAccessError` naming what failed; the change's own error comes
  ///   back unchanged inside `changeFailed`.
  func updateDiagram(
    at url: URL,
    startingFrom start: Diagram?,
    by change: (Diagram) throws -> Diagram,
  ) throws(DiagramFileAccessError) -> DiagramFileUpdate
}
