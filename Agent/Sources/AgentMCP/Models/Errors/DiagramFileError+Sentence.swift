import DiagramFiles

extension DiagramFileError {
  /// What is wrong with the file, as a sentence.
  var sentence: String {
    switch self {
    case .notADiagramFile:
      "It is not a diagram file at all."
    case let .unsupportedFormat(format):
      "It is in format \(format), which this version does not read."
    case let .unknownField(path):
      "It has a field this version does not know, at \(path)."
    case let .malformed(path):
      "A value at \(path) is missing, of the wrong type, or an unknown word."
    case let .invalidDiagram(error):
      "It breaks a rule of diagrams. \(error.sentence)"
    case let .cannotRead(reason):
      "It could not be read: \(reason)."
    case let .cannotWrite(reason):
      "It could not be written: \(reason)."
    }
  }
}
