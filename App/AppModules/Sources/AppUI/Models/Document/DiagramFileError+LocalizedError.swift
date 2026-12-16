import DiagramFiles
import Foundation

extension DiagramFileError: @retroactive LocalizedError {
  /// What went wrong, in one plain sentence.
  public var errorDescription: String? {
    switch self {
    case .notADiagramFile:
      "This file is not a diagram."
    case let .unsupportedFormat(format):
      "This diagram is in format \(format), which this version of the app cannot open."
    case let .unknownField(field):
      "This diagram has a part the app does not know, at \(field)."
    case let .malformed(field):
      "This diagram has a value the app cannot read, at \(field)."
    case .invalidDiagram:
      "This diagram breaks one of the rules every diagram must follow."
    case let .cannotRead(reason):
      "The file could not be read: \(reason)."
    case let .cannotWrite(reason):
      "The file could not be saved: \(reason)."
    }
  }

  /// The same sentence. The system's "could not be opened" alert shows a failure reason
  /// after its own headline and never the description, so without this the person is told
  /// nothing about why.
  public var failureReason: String? {
    errorDescription
  }
}
