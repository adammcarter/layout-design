import Foundation

/// When the watcher reads a seen diagram's file: once its modification time has changed and
/// then stayed the same for `quietTime`, so a burst of saves is read once. A file's first
/// time is only the starting point.
struct WatchSchedule {
  /// How long a changed file must stay the same before it is read.
  static let quietTime = Duration.seconds(5)

  private var lastDates: [URL: Date] = [:]
  private var changedAt: [URL: Duration] = [:]

  /// The files to read now, given each seen file's modification time at the time since the
  /// watcher started. A file missing from the dates is forgotten.
  mutating func filesToRead(
    dates: [URL: Date],
    at time: Duration,
  ) -> [URL] {
    lastDates = lastDates.filter { file, _ in
      dates[file] != nil
    }
    changedAt = changedAt.filter { file, _ in
      dates[file] != nil
    }

    var due: [URL] = []
    for (file, date) in dates.sorted(by: { $0.key.path < $1.key.path }) {
      guard let last = lastDates[file] else {
        lastDates[file] = date
        continue
      }

      if date != last {
        lastDates[file] = date
        changedAt[file] = time
      } else if let since = changedAt[file], time - since >= Self.quietTime {
        due.append(file)
        changedAt[file] = nil
      }
    }
    return due
  }
}
