import CoreDiagram
import DiagramFiles
import Foundation

/// The watcher's work: every two seconds it looks at the modification time of each diagram
/// this reader has seen, never reading the file, since a coordinated read would make the app
/// save. Once a file has changed and then been quiet, it reads it in coordination and, if the
/// person changed something noticeable, writes one line about it and marks it seen. When it
/// watches for a process, it stops at the first look after that process has gone.
public struct DiagramWatcher {
  /// How often the files' times are looked at.
  static let interval = Duration.seconds(2)

  /// How long a coordinated read may wait for an app holding the file.
  static let deadline = Duration.seconds(10)

  private let seen: any SeenDiagramStoring
  private let files: any DiagramFileReading
  private let dates: any ModificationDating
  private let clock: any Clock<Duration>
  private let process: Int32?
  private let processes: any ProcessChecking

  /// Creates the watcher for the reader, with its seen copies in the state folder.
  ///
  /// - Parameters:
  ///   - reader: The reader's id, the same for the session's server, hook and watcher.
  ///   - process: The process the watcher works for: it stops once that process has gone.
  ///     Nil to watch until the task is cancelled.
  public init(
    reader: String,
    process: Int32?,
  ) {
    self.init(
      seen: SeenDiagramFolder(
        reader: reader,
        root: SeenDiagramFolder.root(variables: ProcessInfo.processInfo.environment),
      ),
      files: CoordinatedDiagramFile(deadline: Self.deadline),
      dates: FileModificationDates(),
      clock: ContinuousClock(),
      process: process,
    )
  }

  init(
    seen: any SeenDiagramStoring,
    files: any DiagramFileReading,
    dates: any ModificationDating,
    clock: any Clock<Duration>,
    process: Int32? = nil,
    processes: any ProcessChecking = SystemProcesses(),
  ) {
    self.seen = seen
    self.files = files
    self.dates = dates
    self.clock = clock
    self.process = process
    self.processes = processes
  }

  /// Watches until the task is cancelled, or until the process it works for has gone.
  ///
  /// - Parameter write: Takes each line, one per diagram the person changed.
  public func run(write: (String) -> Void) async {
    var schedule = WatchSchedule()
    var elapsed = Duration.zero
    while !Task.isCancelled {
      if let process, !processes.isRunning(process) {
        return
      }

      var times: [URL: Date] = [:]
      for file in seen.seenFiles() {
        times[file] = dates.modificationDate(of: file)
      }

      for file in schedule.filesToRead(dates: times, at: elapsed) {
        guard let now = try? files.readDiagram(at: file),
              let news = DiagramNews(file: file, now: now, seen: seen)
        else {
          continue
        }

        write("""
        The person changed \(news.name): \(news.lines.joined(separator: "; ")). \
        \(DiagramNews.advice)
        """)
        news.markTold(in: seen)
      }

      do {
        try await clock.sleep(for: Self.interval)
      } catch {
        return
      }
      elapsed += Self.interval
    }
  }
}
