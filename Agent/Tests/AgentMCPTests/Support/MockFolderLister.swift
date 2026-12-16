import Foundation
@testable import AgentMCP

/// Gives the file names it was made with, in that order, for any folder.
struct MockFolderLister: FolderListing {
  let names: [String]

  func fileNames(in _: URL) throws(FolderListingError) -> [String] {
    names
  }
}
