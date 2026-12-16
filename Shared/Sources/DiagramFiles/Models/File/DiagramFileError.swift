import CoreDiagram

/// Why a diagram file could not be read or written.
public enum DiagramFileError: Error, Equatable, Sendable {
  /// The data is not JSON, has no object at the top, or has no whole-number "format".
  case notADiagramFile

  /// The file's format number is not one this version reads; it carries the number.
  case unsupportedFormat(Int)

  /// The file has a field the format does not know; it carries the field's path, such as
  /// "shapes[0].colour", or, when the field's name is not a plain word, the path of the object
  /// holding it, such as "shapes[0]" or "top level".
  case unknownField(String)

  /// A value is missing, of the wrong type, or an unknown word; it carries the value's path,
  /// such as "shapes[0].form".
  case malformed(String)

  /// The diagram breaks one of its rules. An id, preset name or notation that is not well
  /// formed is `malformed` instead, named by its place in the file.
  case invalidDiagram(DiagramError)

  /// The file could not be read; it carries the system's reason.
  case cannotRead(String)

  /// The file could not be written; it carries the system's reason.
  case cannotWrite(String)
}
