import CoreDiagram

/// Why a diagram file could not be read or updated in coordination with other apps.
public enum DiagramFileAccessError: Error {
  /// No file is at the URL, and nothing was given to start a new one from.
  case noSuchFile

  /// The file is there but could not be read; it carries the system's reason.
  case unreadable(String)

  /// The file was read but does not hold a diagram this version reads; it carries the reason.
  case notADiagram(DiagramFileError)

  /// The new diagram could not be written; it carries the system's reason.
  case cannotWrite(String)

  /// The change given to an update threw; it carries that error as it was thrown.
  case changeFailed(any Error)

  /// The deadline passed while the coordination still waited for an app holding the file to
  /// answer; nothing was read or written.
  case timedOut
}
