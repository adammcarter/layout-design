import Foundation
import Testing
@testable import AgentMCP

struct FileSystemFolderMakerTests {
  @Test
  func `makes a folder and every folder above it`() throws {
    let root = try TemporaryFolder()
    let folder = root.url.appending(path: "a/b/diagrams", directoryHint: .isDirectory)

    try FileSystemFolderMaker().makeFolder(at: folder)

    var isFolder: ObjCBool = false
    #expect(FileManager.default.fileExists(atPath: folder.path, isDirectory: &isFolder))
    #expect(isFolder.boolValue)
  }

  @Test
  func `a folder that is already there is fine`() throws {
    let root = try TemporaryFolder()

    try FileSystemFolderMaker().makeFolder(at: root.url)
  }

  @Test
  func `a file in the way is refused`() throws {
    let root = try TemporaryFolder()
    let inTheWay = root.url.appending(path: "diagrams")
    try Data("not a folder".utf8).write(to: inTheWay)

    #expect(throws: FolderMakingError.self) {
      try FileSystemFolderMaker().makeFolder(at: inTheWay)
    }
  }
}
