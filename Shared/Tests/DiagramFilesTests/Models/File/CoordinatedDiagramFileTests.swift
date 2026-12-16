import CoreDiagram
import DiagramFiles
import Foundation
import Testing

/// A change's own failure, which an update must hand back unchanged.
private struct ChangeFailure: Error, Equatable {
  let reason: String
}

/// Reading and updating a diagram file through file coordination, against real temporary files.
///
/// That an open document app saves the person's unsaved edit before a read or an update, and
/// reloads after the write, needs a file presenter, which the system serves on an operation
/// queue; it is measured in the VM with the real app and a real drag, not here.
struct CoordinatedDiagramFileTests {
  private let file = CoordinatedDiagramFile()

  /// Runs the body with a fresh temporary directory, and removes the directory afterwards.
  private func withTemporaryDirectory(_ body: (URL) throws -> Void) throws {
    let directory = FileManager.default.temporaryDirectory
      .appending(
        path: "CoordinatedDiagramFileTests-\(UUID().uuidString)",
        directoryHint: .isDirectory,
      )
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer {
      try? FileManager.default.removeItem(at: directory)
    }

    try body(directory)
  }

  /// The sample diagram with another title.
  private static func retitled(_ diagram: Diagram) throws -> Diagram {
    try diagram.applying([.setTitle("Changed")])
  }

  /// Compact file text the saved format would never write, so a rewrite of the same diagram
  /// still changes the bytes.
  private static let compactText = Sample.fileText(shapes: [Sample.shapeText()])

  @Test
  func `a read gives the diagram in the file`() throws {
    let diagram = try Sample.rich()

    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "sample.diagram")
      try DiagramFile.write(diagram, to: url)

      #expect(try file.readDiagram(at: url) == diagram)
    }
  }

  @Test
  func `reading a missing file is refused as no such file`() throws {
    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "missing.diagram")

      let error = #expect(throws: DiagramFileAccessError.self) {
        try file.readDiagram(at: url)
      }

      guard case .noSuchFile = error else {
        Issue.record("Expected noSuchFile, got \(String(describing: error))")
        return
      }
    }
  }

  @Test
  func `reading a folder is refused as unreadable`() throws {
    try withTemporaryDirectory { directory in
      let error = #expect(throws: DiagramFileAccessError.self) {
        try file.readDiagram(at: directory)
      }

      guard case .unreadable = error else {
        Issue.record("Expected unreadable, got \(String(describing: error))")
        return
      }
    }
  }

  @Test
  func `reading a file that is not a diagram is refused with the reason it is not one`() throws {
    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "other.diagram")
      try Data("not json".utf8).write(to: url)

      let error = #expect(throws: DiagramFileAccessError.self) {
        try file.readDiagram(at: url)
      }

      guard case .notADiagram(.notADiagramFile) = error else {
        Issue.record("Expected notADiagram(notADiagramFile), got \(String(describing: error))")
        return
      }
    }
  }

  @Test
  func `an update writes the changed diagram and gives it with the one before`() throws {
    let diagram = try Sample.rich()
    let changed = try Self.retitled(diagram)

    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "sample.diagram")
      try DiagramFile.write(diagram, to: url)

      let update = try file.updateDiagram(at: url, startingFrom: nil) { stored in
        try Self.retitled(stored)
      }

      #expect(update.before == diagram)
      #expect(update.after == changed)
      #expect(try Data(contentsOf: url) == DiagramFile.encode(changed))
    }
  }

  @Test
  func `an update whose change throws writes nothing and hands back the change's error`() throws {
    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "sample.diagram")
      try Self.compactText.write(to: url)

      let error = #expect(throws: DiagramFileAccessError.self) {
        try file.updateDiagram(at: url, startingFrom: nil) { _ in
          throw ChangeFailure(reason: "refused")
        }
      }

      guard case let .changeFailed(failure) = error else {
        Issue.record("Expected changeFailed, got \(String(describing: error))")
        return
      }

      #expect(failure as? ChangeFailure == ChangeFailure(reason: "refused"))
      #expect(try Data(contentsOf: url) == Self.compactText)
    }
  }

  @Test
  func `an update that changes nothing writes nothing`() throws {
    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "sample.diagram")
      try Self.compactText.write(to: url)

      let update = try file.updateDiagram(at: url, startingFrom: nil) { stored in
        stored
      }

      #expect(update.before == update.after)
      #expect(try Data(contentsOf: url) == Self.compactText)
    }
  }

  @Test
  func `an update of a missing file starts from the diagram supplied and makes the file`() throws {
    let start = Sample.empty
    let changed = try Self.retitled(start)

    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "new.diagram")

      let update = try file.updateDiagram(at: url, startingFrom: start) { stored in
        try Self.retitled(stored)
      }

      #expect(update.before == start)
      #expect(update.after == changed)
      #expect(try Data(contentsOf: url) == DiagramFile.encode(changed))
    }
  }

  @Test
  func `an update of a missing file that leaves the supplied diagram as it is makes no file`(
  ) throws {
    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "new.diagram")

      let update = try file.updateDiagram(at: url, startingFrom: Sample.empty) { stored in
        stored
      }

      #expect(update.after == Sample.empty)
      #expect(!FileManager.default.fileExists(atPath: url.path(percentEncoded: false)))
    }
  }

  @Test
  func `an update of a missing file with nothing to start from is refused as no such file`(
  ) throws {
    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "missing.diagram")
      var isChangeCalled = false

      let error = #expect(throws: DiagramFileAccessError.self) {
        try file.updateDiagram(at: url, startingFrom: nil) { stored in
          isChangeCalled = true
          return stored
        }
      }

      guard case .noSuchFile = error else {
        Issue.record("Expected noSuchFile, got \(String(describing: error))")
        return
      }

      #expect(!isChangeCalled)
      #expect(!FileManager.default.fileExists(atPath: url.path(percentEncoded: false)))
    }
  }

  @Test
  func `an update of a file that is not a diagram is refused and leaves the file alone`() throws {
    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "other.diagram")
      let text = Data("not json".utf8)
      try text.write(to: url)
      var isChangeCalled = false

      let error = #expect(throws: DiagramFileAccessError.self) {
        try file.updateDiagram(at: url, startingFrom: Sample.empty) { stored in
          isChangeCalled = true
          return stored
        }
      }

      guard case .notADiagram(.notADiagramFile) = error else {
        Issue.record("Expected notADiagram(notADiagramFile), got \(String(describing: error))")
        return
      }

      #expect(!isChangeCalled)
      #expect(try Data(contentsOf: url) == text)
    }
  }

  @Test
  func `an update into a missing folder is refused as cannot write`() throws {
    try withTemporaryDirectory { directory in
      let url = directory.appending(path: "no-such-folder/new.diagram")

      let error = #expect(throws: DiagramFileAccessError.self) {
        try file.updateDiagram(at: url, startingFrom: Sample.empty) { stored in
          try Self.retitled(stored)
        }
      }

      guard case .cannotWrite = error else {
        Issue.record("Expected cannotWrite, got \(String(describing: error))")
        return
      }
    }
  }
}
