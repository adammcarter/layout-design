import Foundation

/// Makes folders on disk with the file manager.
struct FileSystemFolderMaker: FolderMaking {
  func makeFolder(at url: URL) throws(FolderMakingError) {
    do {
      try FileManager.default.createDirectory(
        at: url,
        withIntermediateDirectories: true,
      )
    } catch {
      throw .cannotMake(error.localizedDescription)
    }
  }
}
