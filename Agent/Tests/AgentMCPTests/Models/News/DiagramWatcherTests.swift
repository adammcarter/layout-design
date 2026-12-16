import CoreDiagram
import DiagramFiles
import Foundation
import MermaidRender
import Synchronization
import Testing
@testable import AgentMCP

/// When the watcher reads a seen diagram: after its file's time changed and then stayed the
/// same for five seconds.
struct WatchScheduleTests {
  private let shop = URL(fileURLWithPath: "/p/diagrams/shop.diagram")
  private let plan = URL(fileURLWithPath: "/p/diagrams/plan.diagram")
  private let first = Date(timeIntervalSince1970: 1000)
  private let second = Date(timeIntervalSince1970: 2000)
  private let third = Date(timeIntervalSince1970: 3000)

  @Test
  func `a file first seen is the starting point, not a change`() {
    var schedule = WatchSchedule()

    let due = schedule.filesToRead(dates: [shop: first], at: .zero)
    let later = schedule.filesToRead(dates: [shop: first], at: .seconds(10))

    #expect(due.isEmpty)
    #expect(later.isEmpty)
  }

  @Test
  func `a changed file is read once it has been quiet for five seconds, and only once`() {
    var schedule = WatchSchedule()
    _ = schedule.filesToRead(dates: [shop: first], at: .zero)

    let changed = schedule.filesToRead(dates: [shop: second], at: .seconds(2))
    let tooSoon = schedule.filesToRead(dates: [shop: second], at: .seconds(6))
    let quiet = schedule.filesToRead(dates: [shop: second], at: .seconds(7))
    let again = schedule.filesToRead(dates: [shop: second], at: .seconds(20))

    #expect(changed.isEmpty)
    #expect(tooSoon.isEmpty)
    #expect(quiet == [shop])
    #expect(again.isEmpty)
  }

  @Test
  func `a file that keeps changing waits until it is quiet`() {
    var schedule = WatchSchedule()
    _ = schedule.filesToRead(dates: [shop: first, plan: first], at: .zero)
    _ = schedule.filesToRead(dates: [shop: second, plan: second], at: .seconds(2))

    let stillChanging = schedule.filesToRead(dates: [shop: third, plan: second], at: .seconds(8))
    let shopQuiet = schedule.filesToRead(dates: [shop: third, plan: second], at: .seconds(13))

    #expect(stillChanging == [plan])
    #expect(shopQuiet == [shop])
  }

  @Test
  func `a file no longer seen is forgotten, and starts afresh if seen again`() {
    var schedule = WatchSchedule()
    _ = schedule.filesToRead(dates: [shop: first], at: .zero)
    _ = schedule.filesToRead(dates: [shop: second], at: .seconds(2))

    let closed = schedule.filesToRead(dates: [:], at: .seconds(10))
    let reopened = schedule.filesToRead(dates: [shop: third], at: .seconds(12))
    let quiet = schedule.filesToRead(dates: [shop: third], at: .seconds(30))

    #expect(closed.isEmpty)
    #expect(reopened.isEmpty)
    #expect(quiet.isEmpty)
  }
}

/// The watcher's loop, on a clock that never waits.
struct DiagramWatcherTests {
  @Test
  func `holds no Mermaid renderer, so it can never start a web view`() {
    let watcher = DiagramWatcher(
      seen: MockSeenDiagrams(),
      files: CoordinatedDiagramFile(),
      dates: FileModificationDates(),
      clock: ContinuousClock(),
    )

    let held = Mirror(reflecting: watcher).children.map(\.value)

    #expect(!held.isEmpty)
    #expect(!held.contains { value in value is any MermaidRendering })
  }

  private let seen = MockSeenDiagrams()

  @Test
  func `polls every two seconds and prints one line when a change has been quiet`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let file = diagramFile("shop", in: project.url)
    try seen.markSeen(shopDiagram(), in: file, summary: nil)
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.remove(identifier("note-1")), .setTitle("Shop v2")])
    }
    let clock = CountingClock(sleeps: 6)
    let watcher = DiagramWatcher(
      seen: seen,
      files: CoordinatedDiagramFile(),
      dates: ScriptedDates([Date(timeIntervalSince1970: 1), Date(timeIntervalSince1970: 2)]),
      clock: clock,
    )

    let lines = Lines()
    await watcher.run(write: lines.append)

    #expect(lines.all == [
      """
      The person changed shop: retitled the diagram "Shop" to "Shop v2"; removed note-1 \
      "Busy". Do not list these back to the person; act on one only if it changes your work.
      """,
    ])
    #expect(clock.durations == Array(repeating: .seconds(2), count: 6))
    #expect(try seen.seenDiagram(for: file)?.diagram == savedDiagram("shop", in: project.url))
  }

  @Test
  func `a closed diagram the person changed prints nothing`() async throws {
    let state = try TemporaryFolder()
    let store = SeenDiagramFolder(reader: "pid-123", root: state.url)
    let project = try project(holding: shopDiagram(), as: "shop")
    let file = diagramFile("shop", in: project.url)
    try store.markSeen(shopDiagram(), in: file, summary: nil)
    store.close(file)
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.setTitle("Shop v2")])
    }
    let watcher = DiagramWatcher(
      seen: store,
      files: CoordinatedDiagramFile(),
      dates: ScriptedDates([Date(timeIntervalSince1970: 1), Date(timeIntervalSince1970: 2)]),
      clock: CountingClock(sleeps: 6),
    )

    let lines = Lines()
    await watcher.run(write: lines.append)

    #expect(lines.all.isEmpty)
  }

  @Test
  func `a file whose time changed with nothing the person did prints nothing`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let file = diagramFile("shop", in: project.url)
    try seen.markSeen(shopDiagram(), in: file, summary: nil)
    let watcher = DiagramWatcher(
      seen: seen,
      files: CoordinatedDiagramFile(),
      dates: ScriptedDates([Date(timeIntervalSince1970: 1), Date(timeIntervalSince1970: 2)]),
      clock: CountingClock(sleeps: 6),
    )

    let lines = Lines()
    await watcher.run(write: lines.append)

    #expect(lines.all.isEmpty)
  }

  @Test
  func `stops at the first poll after the reader's process has gone`() async {
    let processes = ScriptedProcesses([true, true, false])
    let clock = CountingClock(sleeps: 100)
    let watcher = DiagramWatcher(
      seen: seen,
      files: CoordinatedDiagramFile(),
      dates: ScriptedDates([Date(timeIntervalSince1970: 1)]),
      clock: clock,
      process: 4242,
      processes: processes,
    )

    await watcher.run { _ in
      Issue.record("Nothing was seen, so nothing is printed")
    }

    #expect(clock.durations.count == 2)
    #expect(processes.asked == [4242, 4242, 4242])
  }

  @Test
  func `with no process to watch, it asks about none and runs until cancelled`() async {
    let processes = ScriptedProcesses([false])
    let clock = CountingClock(sleeps: 3)
    let watcher = DiagramWatcher(
      seen: seen,
      files: CoordinatedDiagramFile(),
      dates: ScriptedDates([Date(timeIntervalSince1970: 1)]),
      clock: clock,
      process: nil,
      processes: processes,
    )

    await watcher.run { _ in
      Issue.record("Nothing was seen, so nothing is printed")
    }

    #expect(clock.durations.count == 3)
    #expect(processes.asked.isEmpty)
  }

  @Test
  func `the file system's modification date is the file's own`() throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let file = diagramFile("shop", in: project.url)
    let date = Date(timeIntervalSince1970: 1_700_000_000)
    try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: file.path)

    #expect(FileModificationDates().modificationDate(of: file) == date)
    #expect(FileModificationDates().modificationDate(of: project.url.appending(path: "x")) == nil)
  }
}

/// A clock whose every sleep returns at once and is recorded, until the last one allowed,
/// which throws as a cancelled sleep does.
final class CountingClock: Clock {
  private let limit: Int
  private let slept = Mutex<[Duration]>([])

  init(sleeps limit: Int) {
    self.limit = limit
  }

  var durations: [Duration] {
    slept.withLock { slept in
      slept
    }
  }

  var now: ContinuousClock.Instant {
    .now
  }

  var minimumResolution: Duration {
    .zero
  }

  func sleep(
    until deadline: ContinuousClock.Instant,
    tolerance _: Duration?,
  ) async throws {
    let count = slept.withLock { slept in
      slept.append(Self.rounded(ContinuousClock.Instant.now.duration(to: deadline)))
      return slept.count
    }
    if count >= limit {
      throw CancellationError()
    }
  }

  /// The duration to the nearest second, as asked for, without the time spent asking.
  private static func rounded(_ duration: Duration) -> Duration {
    .seconds((Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18)
      .rounded())
  }
}

/// Says whether a process runs from a script, one answer per call, then the last for ever,
/// and records each process asked about.
final class ScriptedProcesses: ProcessChecking {
  private let answers: Mutex<[Bool]>
  private let questions = Mutex<[Int32]>([])

  init(_ answers: [Bool]) {
    self.answers = Mutex(answers)
  }

  var asked: [Int32] {
    questions.withLock { questions in
      questions
    }
  }

  func isRunning(_ process: Int32) -> Bool {
    questions.withLock { questions in
      questions.append(process)
    }
    return answers.withLock { answers in
      answers.count > 1 ? answers.removeFirst() : answers.first ?? false
    }
  }
}

/// Gives the dates it was made with, one per call, then the last one for ever.
final class ScriptedDates: ModificationDating {
  private let dates: Mutex<[Date]>

  init(_ dates: [Date]) {
    self.dates = Mutex(dates)
  }

  func modificationDate(of _: URL) -> Date? {
    dates.withLock { dates in
      dates.count > 1 ? dates.removeFirst() : dates.first
    }
  }
}
