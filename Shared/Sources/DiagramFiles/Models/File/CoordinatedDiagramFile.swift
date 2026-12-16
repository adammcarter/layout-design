import CoreDiagram
import Foundation

/// Reads and updates diagram files through the Mac's file coordination, so that an app with the
/// file open takes part.
///
/// A read uses the default reading options, which make an app with the file open save the
/// person's unsaved edit first; reading without changes would miss that edit. An update reads
/// and writes in one coordination whose write is for merging, which makes that app save the
/// person's unsaved edit before the update reads, so the change is made on top of it; with a
/// plain write option the coordination is granted at once and the edit is lost. A write is a
/// coordinated write, which makes an open window reload the file; a plain write is never
/// noticed. Both block until the coordination is granted and the access is done, or, when a
/// deadline is given, until the deadline passes while the coordination is still waiting: then
/// the coordination is cancelled, nothing is read or written, and the call throws `timedOut`.
public struct CoordinatedDiagramFile: DiagramFileReading, DiagramFileUpdating {
  private let deadline: Duration?
  private let clock: any Clock<Duration>
  private let makeCoordinator: () -> any FileCoordinating

  /// Creates a value.
  ///
  /// - Parameters:
  ///   - deadline: How long a read or update may wait for an app holding the file to answer;
  ///     nil waits for as long as it takes.
  ///   - clock: The clock the deadline is measured on.
  public init(
    deadline: Duration? = nil,
    clock: any Clock<Duration> = ContinuousClock(),
  ) {
    self.init(deadline: deadline, clock: clock) {
      NSFileCoordinator()
    }
  }

  /// Creates a value whose coordinations go through the coordinators the factory makes, one for
  /// each read or update.
  init(
    deadline: Duration?,
    clock: any Clock<Duration>,
    makeCoordinator: @escaping () -> any FileCoordinating,
  ) {
    self.deadline = deadline
    self.clock = clock
    self.makeCoordinator = makeCoordinator
  }

  public func readDiagram(at url: URL) throws(DiagramFileAccessError) -> Diagram {
    let coordinator = makeCoordinator()
    let watchdog = startWatchdog(cancelling: coordinator)
    defer {
      watchdog?.cancel()
    }

    var result: Result<Diagram, DiagramFileAccessError> = .failure(.unreadable("Not read"))
    var coordinationError: NSError?
    coordinator.coordinate(
      readingItemAt: url,
      options: [],
      error: &coordinationError,
    ) { readingURL in
      watchdog?.cancel()
      result = Result { () throws(DiagramFileAccessError) in
        try Self.diagram(at: readingURL)
      }
    }

    if let coordinationError {
      throw Self.failure(coordinationError) ?? .unreadable(coordinationError.localizedDescription)
    }

    return try result.get()
  }

  public func updateDiagram(
    at url: URL,
    startingFrom start: Diagram?,
    by change: (Diagram) throws -> Diagram,
  ) throws(DiagramFileAccessError) -> DiagramFileUpdate {
    let coordinator = makeCoordinator()
    let watchdog = startWatchdog(cancelling: coordinator)
    defer {
      watchdog?.cancel()
    }

    var result: Result<DiagramFileUpdate, DiagramFileAccessError> =
      .failure(.unreadable("Not read"))
    var coordinationError: NSError?
    coordinator.coordinate(
      readingAndWritingItemAt: url,
      readingOptions: [],
      writingOptions: .forMerging,
      error: &coordinationError,
    ) { readingURL, writingURL in
      watchdog?.cancel()
      result = Result { () throws(DiagramFileAccessError) in
        try Self.update(
          readingURL: readingURL,
          writingURL: writingURL,
          startingFrom: start,
          by: change,
          coordinator: coordinator,
        )
      }
    }

    if let coordinationError {
      throw Self.failure(coordinationError) ?? .unreadable(coordinationError.localizedDescription)
    }

    return try result.get()
  }

  /// A task that cancels the coordinator's waiting call once the deadline has passed on the
  /// clock; nil when there is no deadline. The caller cancels the task as soon as the access
  /// is granted, so a granted access is never cut short.
  private func startWatchdog(cancelling coordinator: any FileCoordinating)
    -> Task<Void, any Error>?
  {
    guard let deadline else {
      return nil
    }

    // NSFileCoordinator documents cancel() as callable from anywhere at any time, which is
    // all the watchdog does with it.
    nonisolated(unsafe) let waiting = coordinator
    let clock = clock
    return Task {
      try await clock.sleep(for: deadline)
      waiting.cancel()
    }
  }

  /// The error a cancelled coordination gives: the deadline passed while it waited.
  private static func failure(_ error: NSError) -> DiagramFileAccessError? {
    guard error.domain == NSCocoaErrorDomain, error.code == NSUserCancelledError else {
      return nil
    }

    return .timedOut
  }

  /// Reads, changes and writes inside the coordination that is already granted; the write is
  /// coordinated again, as the read-and-write coordination allows, so the file's presenters
  /// hear of it.
  private static func update(
    readingURL: URL,
    writingURL: URL,
    startingFrom start: Diagram?,
    by change: (Diagram) throws -> Diagram,
    coordinator: any FileCoordinating,
  ) throws(DiagramFileAccessError) -> DiagramFileUpdate {
    let before: Diagram
    do {
      before = try diagram(at: readingURL)
    } catch .noSuchFile {
      guard let start else {
        throw .noSuchFile
      }

      before = start
    }

    let after: Diagram
    do {
      after = try change(before)
    } catch {
      throw .changeFailed(error)
    }

    guard after != before else {
      return DiagramFileUpdate(before: before, after: after)
    }

    try write(
      after,
      to: writingURL,
      coordinator: coordinator,
    )
    return DiagramFileUpdate(before: before, after: after)
  }

  /// The diagram in the file, read with no coordination of its own.
  private static func diagram(at url: URL) throws(DiagramFileAccessError) -> Diagram {
    let data: Data
    do {
      data = try Data(contentsOf: url)
    } catch CocoaError.fileReadNoSuchFile {
      throw .noSuchFile
    } catch {
      throw .unreadable(error.localizedDescription)
    }

    do {
      return try DiagramFile.decode(data)
    } catch {
      throw .notADiagram(error)
    }
  }

  /// Writes the diagram's bytes to the file atomically, in a coordinated write.
  private static func write(
    _ diagram: Diagram,
    to url: URL,
    coordinator: any FileCoordinating,
  ) throws(DiagramFileAccessError) {
    let data: Data
    do {
      data = try DiagramFile.encode(diagram)
    } catch {
      throw .cannotWrite(String(describing: error))
    }

    var writeError: (any Error)?
    var coordinationError: NSError?
    coordinator.coordinate(
      writingItemAt: url,
      options: [],
      error: &coordinationError,
    ) { writingURL in
      do {
        try data.write(to: writingURL, options: .atomic)
      } catch {
        writeError = error
      }
    }

    if let coordinationError, let failure = failure(coordinationError) {
      throw failure
    }

    if let failure = writeError ?? coordinationError {
      throw .cannotWrite(failure.localizedDescription)
    }
  }
}
