import CoreDiagram
import DiagramFiles
import Foundation
import Testing

struct DiagramFileDiskTests {
  /// Runs the body with a fresh temporary directory, and removes the directory afterwards.
  private func withTemporaryDirectory(_ body: (URL) throws -> Void) throws {
    let directory = FileManager.default.temporaryDirectory
      .appending(path: "DiagramFilesTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer {
      try? FileManager.default.removeItem(at: directory)
    }

    try body(directory)
  }

  @Test
  func `a written file reads back as the same diagram with encode's bytes`() throws {
    let diagram = try Sample.rich()

    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "sample.\(DiagramFile.fileExtension)")

      try DiagramFile.write(diagram, to: url)

      #expect(try DiagramFile.read(contentsOf: url) == diagram)
      #expect(try Data(contentsOf: url) == DiagramFile.encode(diagram))
    }
  }

  @Test
  func `writing again replaces the file`() throws {
    let first = try Sample.rich()
    let second = Sample.empty

    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "sample.diagram")

      try DiagramFile.write(first, to: url)
      try DiagramFile.write(second, to: url)

      #expect(try DiagramFile.read(contentsOf: url) == second)
    }
  }

  @Test
  func `reading a missing file is refused as cannot read`() throws {
    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "missing.diagram")

      let error = #expect(throws: DiagramFileError.self) {
        try DiagramFile.read(contentsOf: url)
      }

      guard case .cannotRead = error else {
        Issue.record("Expected cannotRead, got \(String(describing: error))")
        return
      }
    }
  }

  @Test
  func `writing into a missing directory is refused as cannot write`() throws {
    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "no-such-folder/sample.diagram")

      let error = #expect(throws: DiagramFileError.self) {
        try DiagramFile.write(Sample.empty, to: url)
      }

      guard case .cannotWrite = error else {
        Issue.record("Expected cannotWrite, got \(String(describing: error))")
        return
      }
    }
  }
}
