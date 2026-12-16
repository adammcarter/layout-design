import Foundation

/// Reads a file's modification time from the file system.
struct FileModificationDates: ModificationDating {
  func modificationDate(of file: URL) -> Date? {
    let attributes = try? FileManager.default.attributesOfItem(atPath: file.path)
    return attributes?[.modificationDate] as? Date
  }
}
