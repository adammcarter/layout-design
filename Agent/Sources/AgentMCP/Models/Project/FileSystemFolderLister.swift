import Foundation

/// Lists folders on disk with the file manager.
struct FileSystemFolderLister: FolderListing {
  func fileNames(in folder: URL) throws(FolderListingError) -> [String] {
    do {
      return try FileManager.default.contentsOfDirectory(atPath: folder.path)
    } catch CocoaError.fileReadNoSuchFile {
      return []
    } catch {
      throw .cannotList(error.localizedDescription)
    }
  }
}
