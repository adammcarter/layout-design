import Foundation

/// Lists the names of the files in a folder.
protocol FolderListing: Sendable {
  /// The names of the files in the folder, in no order; none when the folder is not there.
  func fileNames(in folder: URL) throws(FolderListingError) -> [String]
}

/// Why a folder could not be listed.
enum FolderListingError: Error, Equatable {
  /// The system refused; it carries the system's reason.
  case cannotList(String)
}
