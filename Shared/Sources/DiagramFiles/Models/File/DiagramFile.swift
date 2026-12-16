import CoreDiagram
import Foundation

/// The saved-file format: one diagram per file, as JSON text.
///
/// The same diagram always gives the same bytes: keys sorted, pretty-printed, slashes not
/// escaped, one trailing newline. Reading is strict: anything not fully understood is
/// refused with a named reason, never half-opened.
public enum DiagramFile {
  /// The format number this version writes and the only one it reads.
  public static let formatVersion = 2

  /// The file name extension for a saved diagram.
  public static let fileExtension = "diagram"

  /// The diagram's file bytes.
  ///
  /// - Throws: `DiagramFileError.cannotWrite` if the diagram cannot be spelled as JSON.
  public static func encode(_ diagram: Diagram) throws(DiagramFileError) -> Data {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [
      .prettyPrinted,
      .sortedKeys,
      .withoutEscapingSlashes,
    ]

    do {
      var data = try encoder.encode(DiagramRecord(diagram))
      data.append(UInt8(ascii: "\n"))
      return data
    } catch {
      throw .cannotWrite(String(describing: error))
    }
  }

  /// The diagram the file bytes hold.
  ///
  /// The format number is checked before anything else in the file is looked at.
  ///
  /// - Throws: The `DiagramFileError` naming the first problem found.
  public static func decode(_ data: Data) throws(DiagramFileError) -> Diagram {
    let decoder = JSONDecoder()

    let format: Int
    do {
      format = try decoder.decode(FormatRecord.self, from: data).format
    } catch {
      throw .notADiagramFile
    }

    guard format == formatVersion else {
      throw .unsupportedFormat(format)
    }

    let record: DiagramRecord
    do {
      record = try decoder.decode(DiagramRecord.self, from: data)
    } catch let error as DiagramFileError {
      throw error
    } catch let error as DiagramError {
      throw .invalidDiagram(error)
    } catch let error as DecodingError {
      throw FilePath.fileError(for: error)
    } catch {
      throw .notADiagramFile
    }

    do {
      return try record.makeDiagram()
    } catch {
      throw .invalidDiagram(error)
    }
  }
}
