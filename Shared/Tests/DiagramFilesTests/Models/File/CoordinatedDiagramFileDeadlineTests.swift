import CoreDiagram
import DiagramFiles
import Foundation
import Testing

/// A coordinated read or update with a deadline, against real temporary files. Another
/// coordinator in this process holds the file in a writing coordination, which blocks until the
/// test writes a byte to a pipe; that stands in for an app that does not answer.
struct CoordinatedDiagramFileDeadlineTests {
  /// A deadline long enough never to pass in a test that is not waiting on anything.
  private static let generous = Duration.seconds(60)

  /// A deadline that passes soon after a waiting coordination starts.
  private static let short = Duration.milliseconds(300)

  @Test
  func `a deadline that never passes changes nothing about a read or an update`() throws {
    let file = CoordinatedDiagramFile(deadline: Self.generous)
    let diagram = try Sample.rich()
    let folder = try TemporaryDirectory()
    let url = folder.url.appending(path: "sample.diagram")
    try DiagramFile.write(diagram, to: url)

    let read = try file.readDiagram(at: url)
    let update = try file.updateDiagram(at: url, startingFrom: nil) { stored in
      try stored.applying([.setTitle("Changed")])
    }

    #expect(read == diagram)
    #expect(update.before == diagram)
    #expect(try DiagramFile.read(contentsOf: url) == update.after)
  }

  @Test(.timeLimit(.minutes(1)))
  func `a read still waiting when the deadline passes is cancelled and refused as timed out`(
  ) async throws {
    let folder = try TemporaryDirectory()
    let url = folder.url.appending(path: "sample.diagram")
    try DiagramFile.write(Sample.rich(), to: url)
    let file = CoordinatedDiagramFile(deadline: Self.short)

    let error = try await whileHeld(url) {
      #expect(throws: DiagramFileAccessError.self) {
        try file.readDiagram(at: url)
      }
    }

    guard case .timedOut = error else {
      Issue.record("Expected timedOut, got \(String(describing: error))")
      return
    }
  }

  @Test(.timeLimit(.minutes(1)))
  func `an update still waiting when the deadline passes writes nothing and is refused`(
  ) async throws {
    let folder = try TemporaryDirectory()
    let url = folder.url.appending(path: "sample.diagram")
    try DiagramFile.write(Sample.rich(), to: url)
    let bytes = try Data(contentsOf: url)
    let file = CoordinatedDiagramFile(deadline: Self.short)
    var isChangeCalled = false

    let error = try await whileHeld(url) {
      #expect(throws: DiagramFileAccessError.self) {
        try file.updateDiagram(at: url, startingFrom: nil) { stored in
          isChangeCalled = true
          return try stored.applying([.setTitle("Changed")])
        }
      }
    }

    guard case .timedOut = error else {
      Issue.record("Expected timedOut, got \(String(describing: error))")
      return
    }

    #expect(!isChangeCalled)
    #expect(try Data(contentsOf: url) == bytes)
  }

  @Test(.timeLimit(.minutes(1)))
  func `an update that waits for another writer starts from what that writer wrote`() async throws {
    let folder = try TemporaryDirectory()
    let url = folder.url.appending(path: "sample.diagram")
    let first = try Sample.rich()
    let written = try first.applying([.setTitle("Written while held")])
    try DiagramFile.write(first, to: url)
    let release = Pipe()
    let (held, holding) = AsyncStream.makeStream(of: Void.self)
    let holder = Task.detached {
      var error: NSError?
      NSFileCoordinator().coordinate(writingItemAt: url, options: [], error: &error) { writingURL in
        holding.yield()
        _ = try? release.fileHandleForReading.read(upToCount: 1)
        try? DiagramFile.write(written, to: writingURL)
      }
    }
    for await _ in held {
      break
    }

    let update = Task.detached {
      try CoordinatedDiagramFile(deadline: Self.generous).updateDiagram(
        at: url,
        startingFrom: nil,
      ) { stored in
        try stored.applying([.setTitle("Changed")])
      }
    }
    try await Task.sleep(for: .milliseconds(200))
    try release.fileHandleForWriting.write(contentsOf: Data([1]))
    await holder.value
    let result = try await update.value

    #expect(result.before == written)
    #expect(try DiagramFile.read(contentsOf: url) == result.after)
  }

  /// Runs the body while another coordinator holds the file in a writing coordination, then
  /// lets that coordination go.
  private func whileHeld<Result>(
    _ url: URL,
    _ body: () throws -> Result,
  ) async throws -> Result {
    let release = Pipe()
    let (held, holding) = AsyncStream.makeStream(of: Void.self)
    let holder = Task.detached {
      var error: NSError?
      NSFileCoordinator().coordinate(writingItemAt: url, options: [], error: &error) { _ in
        holding.yield()
        _ = try? release.fileHandleForReading.read(upToCount: 1)
      }
    }
    for await _ in held {
      break
    }

    let result = Swift.Result {
      try body()
    }
    try release.fileHandleForWriting.write(contentsOf: Data([1]))
    await holder.value
    return try result.get()
  }
}

/// A fresh folder under the system's temporary folder, removed when the value goes.
private final class TemporaryDirectory {
  let url: URL

  init() throws {
    url = FileManager.default.temporaryDirectory
      .appending(path: "DeadlineTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
  }

  deinit {
    try? FileManager.default.removeItem(at: url)
  }
}
