import CoreDiagram
import Foundation

public extension DiagramFile {
  /// The diagram in the file at the URL.
  ///
  /// - Throws: `DiagramFileError.cannotRead` with the system's reason when the file cannot
  ///   be read, or the error `decode(_:)` gives for its contents.
  static func read(contentsOf url: URL) throws(DiagramFileError) -> Diagram {
    let data: Data
    do {
      data = try Data(contentsOf: url)
    } catch {
      throw .cannotRead(error.localizedDescription)
    }

    return try decode(data)
  }

  /// Writes the diagram to the file at the URL, replacing it atomically.
  ///
  /// - Throws: `DiagramFileError.cannotWrite` with the system's reason when the file cannot
  ///   be written.
  static func write(
    _ diagram: Diagram,
    to url: URL,
  ) throws(DiagramFileError) {
    let data = try encode(diagram)

    do {
      try data.write(
        to: url,
        options: .atomic,
      )
    } catch {
      throw .cannotWrite(error.localizedDescription)
    }
  }
}
