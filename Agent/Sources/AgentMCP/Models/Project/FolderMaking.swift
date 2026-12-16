import Foundation

/// Makes a folder, and every folder above it, when it is not there yet.
protocol FolderMaking: Sendable {
  func makeFolder(at url: URL) throws(FolderMakingError)
}

/// Why a folder could not be made.
enum FolderMakingError: Error, Equatable {
  /// The system refused; it carries the system's reason.
  case cannotMake(String)
}
