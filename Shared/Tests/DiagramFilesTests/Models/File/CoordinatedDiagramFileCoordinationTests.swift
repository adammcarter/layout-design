import CoreDiagram
import Foundation
import Testing
@testable import DiagramFiles

/// A coordinator that notes the options each coordination asks for, then hands the call to a
/// real `NSFileCoordinator`, so the access still happens on the real file.
private final class RecordingCoordinator: FileCoordinating {
  /// One coordination asked for, with its options.
  enum Call: Equatable {
    case reading(NSFileCoordinator.ReadingOptions)
    case readingAndWriting(NSFileCoordinator.ReadingOptions, NSFileCoordinator.WritingOptions)
    case writing(NSFileCoordinator.WritingOptions)
  }

  private let coordinator = NSFileCoordinator()
  private(set) var calls: [Call] = []

  /// One element for each cancel; a cancel can come from another thread, so it is not noted in
  /// `calls`.
  let cancels: AsyncStream<Void>
  private let cancelling: AsyncStream<Void>.Continuation

  init() {
    (cancels, cancelling) = AsyncStream.makeStream(of: Void.self)
  }

  func coordinate(
    readingItemAt url: URL,
    options: NSFileCoordinator.ReadingOptions,
    error outError: NSErrorPointer,
    byAccessor reader: (URL) -> Void,
  ) {
    calls.append(.reading(options))
    coordinator.coordinate(
      readingItemAt: url,
      options: options,
      error: outError,
      byAccessor: reader,
    )
  }

  func coordinate(
    readingAndWritingItemAt url: URL,
    readingOptions: NSFileCoordinator.ReadingOptions,
    writingOptions: NSFileCoordinator.WritingOptions,
    error outError: NSErrorPointer,
    byAccessor readerWriter: (URL, URL) -> Void,
  ) {
    calls.append(.readingAndWriting(readingOptions, writingOptions))
    coordinator.coordinate(
      readingItemAt: url,
      options: readingOptions,
      writingItemAt: url,
      options: writingOptions,
      error: outError,
      byAccessor: readerWriter,
    )
  }

  func coordinate(
    writingItemAt url: URL,
    options: NSFileCoordinator.WritingOptions,
    error outError: NSErrorPointer,
    byAccessor writer: (URL) -> Void,
  ) {
    calls.append(.writing(options))
    coordinator.coordinate(
      writingItemAt: url,
      options: options,
      error: outError,
      byAccessor: writer,
    )
  }

  func cancel() {
    cancelling.yield()
    coordinator.cancel()
  }

  /// How many cancels have come so far; ends the stream.
  func cancelCount() async -> Int {
    cancelling.finish()
    var count = 0
    for await _ in cancels {
      count += 1
    }
    return count
  }
}

/// The options a read and an update ask the file coordination for. They are what make an app
/// with the file open save the person's unsaved edit first, which only a real app shows (in the
/// VM); here the options themselves are checked.
struct CoordinatedDiagramFileCoordinationTests {
  /// A deadline long enough never to pass in a test that is not waiting on anything.
  private static let generous = Duration.seconds(60)

  /// A deadline that passes soon after a waiting coordination starts.
  private static let short = Duration.milliseconds(300)

  @Test
  func `a read asks for reading with the default options, never without changes`() throws {
    let folder = try CoordinationTestFolder()
    let url = folder.url.appending(path: "sample.diagram")
    let diagram = try Sample.rich()
    try DiagramFile.write(diagram, to: url)
    let coordinator = RecordingCoordinator()
    let file = CoordinatedDiagramFile(deadline: nil, clock: ContinuousClock()) {
      coordinator
    }

    #expect(try file.readDiagram(at: url) == diagram)
    #expect(coordinator.calls == [.reading([])])
    #expect(!coordinator.calls.contains(.reading(.withoutChanges)))
  }

  @Test
  func `an update asks in one coordination for default reading and writing for merging`() throws {
    let folder = try CoordinationTestFolder()
    let url = folder.url.appending(path: "sample.diagram")
    try DiagramFile.write(Sample.rich(), to: url)
    let coordinator = RecordingCoordinator()
    let file = CoordinatedDiagramFile(deadline: nil, clock: ContinuousClock()) {
      coordinator
    }

    _ = try file.updateDiagram(at: url, startingFrom: nil) { stored in
      stored
    }

    #expect(coordinator.calls == [.readingAndWriting([], .forMerging)])
  }

  @Test
  func `an update's write is asked of the same coordinator inside its coordination`() throws {
    let folder = try CoordinationTestFolder()
    let url = folder.url.appending(path: "sample.diagram")
    try DiagramFile.write(Sample.rich(), to: url)
    let coordinator = RecordingCoordinator()
    var madeCount = 0
    let file = CoordinatedDiagramFile(deadline: nil, clock: ContinuousClock()) {
      madeCount += 1
      return coordinator
    }

    let update = try file.updateDiagram(at: url, startingFrom: nil) { stored in
      try stored.applying([.setTitle("Changed")])
    }

    #expect(madeCount == 1)
    #expect(coordinator.calls == [.readingAndWriting([], .forMerging), .writing([])])
    #expect(try DiagramFile.read(contentsOf: url) == update.after)
  }

  @Test(.timeLimit(.minutes(1)))
  func `a passed deadline cancels the coordinator the read was asked of`() async throws {
    let folder = try CoordinationTestFolder()
    let url = folder.url.appending(path: "sample.diagram")
    try DiagramFile.write(Sample.rich(), to: url)
    let coordinator = RecordingCoordinator()
    let file = CoordinatedDiagramFile(deadline: Self.short, clock: ContinuousClock()) {
      coordinator
    }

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
    // Lets the file go after a while even when nothing cancels the read, so a read that is
    // never cancelled fails this test instead of waiting forever.
    let fallback = Task.detached {
      try await Task.sleep(for: .seconds(10))
      try release.fileHandleForWriting.write(contentsOf: Data([1]))
    }

    let error = #expect(throws: DiagramFileAccessError.self) {
      try file.readDiagram(at: url)
    }
    fallback.cancel()
    try release.fileHandleForWriting.write(contentsOf: Data([1]))
    await holder.value

    guard case .timedOut = error else {
      Issue.record("Expected timedOut, got \(String(describing: error))")
      return
    }

    #expect(await coordinator.cancelCount() == 1)
  }
}

/// A fresh folder under the system's temporary folder, removed when the value goes.
private final class CoordinationTestFolder {
  let url: URL

  init() throws {
    url = FileManager.default.temporaryDirectory
      .appending(path: "CoordinationTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
  }

  deinit {
    try? FileManager.default.removeItem(at: url)
  }
}
