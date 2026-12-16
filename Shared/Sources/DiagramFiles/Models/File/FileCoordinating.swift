import Foundation

/// The file coordination calls `CoordinatedDiagramFile` makes, so a test can see the options
/// each call asks for. `NSFileCoordinator` is the one real conformance.
protocol FileCoordinating: AnyObject {
  /// Coordinates a read of the item.
  func coordinate(
    readingItemAt url: URL,
    options: NSFileCoordinator.ReadingOptions,
    error outError: NSErrorPointer,
    byAccessor reader: (URL) -> Void,
  )

  /// Coordinates a read and a write of the item, as one coordination.
  func coordinate(
    readingAndWritingItemAt url: URL,
    readingOptions: NSFileCoordinator.ReadingOptions,
    writingOptions: NSFileCoordinator.WritingOptions,
    error outError: NSErrorPointer,
    byAccessor readerWriter: (URL, URL) -> Void,
  )

  /// Coordinates a write of the item.
  func coordinate(
    writingItemAt url: URL,
    options: NSFileCoordinator.WritingOptions,
    error outError: NSErrorPointer,
    byAccessor writer: (URL) -> Void,
  )

  /// Cancels the coordination that is waiting, from any thread.
  func cancel()
}

extension NSFileCoordinator: FileCoordinating {
  func coordinate(
    readingAndWritingItemAt url: URL,
    readingOptions: NSFileCoordinator.ReadingOptions,
    writingOptions: NSFileCoordinator.WritingOptions,
    error outError: NSErrorPointer,
    byAccessor readerWriter: (URL, URL) -> Void,
  ) {
    coordinate(
      readingItemAt: url,
      options: readingOptions,
      writingItemAt: url,
      options: writingOptions,
      error: outError,
      byAccessor: readerWriter,
    )
  }
}
