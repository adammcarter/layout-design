import Foundation

/// Gives a file's modification time, without reading or coordinating the file.
protocol ModificationDating: Sendable {
  /// The file's modification time, or nil when there is no file.
  func modificationDate(of file: URL) -> Date?
}
