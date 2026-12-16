import Synchronization

/// A clock that moves only when a test advances it.
final class ManualClock: Clock {
  struct Instant: InstantProtocol {
    let offset: Duration

    static func < (
      lhs: Instant,
      rhs: Instant,
    ) -> Bool {
      lhs.offset < rhs.offset
    }

    func advanced(by duration: Duration) -> Instant {
      Instant(offset: offset + duration)
    }

    func duration(to other: Instant) -> Duration {
      other.offset - offset
    }
  }

  private struct Sleeper {
    let deadline: Instant
    let continuation: CheckedContinuation<Void, any Error>
  }

  private struct State {
    var now = Instant(offset: .zero)
    var nextIdentifier = 0
    var sleepers: [Int: Sleeper] = [:]
    var watchers: [CheckedContinuation<Void, Never>] = []
  }

  private let state = Mutex(State())

  var now: Instant {
    state.withLock { $0.now }
  }

  var minimumResolution: Duration {
    .zero
  }

  func sleep(
    until deadline: Instant,
    tolerance _: Duration?,
  ) async throws {
    let identifier = state.withLock { state in
      state.nextIdentifier += 1
      return state.nextIdentifier
    }

    try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { continuation in
        register(
          Sleeper(deadline: deadline, continuation: continuation),
          as: identifier,
        )
      }
    } onCancel: {
      let sleeper = state.withLock { state in
        state.sleepers.removeValue(forKey: identifier)
      }
      sleeper?.continuation.resume(throwing: CancellationError())
    }
  }

  /// Returns once something is asleep on this clock.
  func waitForSleeper() async {
    await withCheckedContinuation { continuation in
      let hasSleeper = state.withLock { state in
        if state.sleepers.isEmpty {
          state.watchers.append(continuation)
          return false
        }
        return true
      }
      if hasSleeper {
        continuation.resume()
      }
    }
  }

  func advance(by duration: Duration) {
    let due = state.withLock { state in
      state.now = state.now.advanced(by: duration)
      let now = state.now
      let due = state.sleepers.filter { $0.value.deadline <= now }
      for identifier in due.keys {
        state.sleepers[identifier] = nil
      }
      return Array(due.values)
    }
    for sleeper in due {
      sleeper.continuation.resume()
    }
  }

  private func register(
    _ sleeper: Sleeper,
    as identifier: Int,
  ) {
    enum Outcome {
      case wakeNow
      case cancelled
      case asleep([CheckedContinuation<Void, Never>])
    }

    let outcome = state.withLock { state -> Outcome in
      if Task.isCancelled {
        return .cancelled
      }
      if sleeper.deadline <= state.now {
        return .wakeNow
      }
      state.sleepers[identifier] = sleeper
      let watchers = state.watchers
      state.watchers = []
      return .asleep(watchers)
    }

    switch outcome {
    case .wakeNow:
      sleeper.continuation.resume()
    case .cancelled:
      sleeper.continuation.resume(throwing: CancellationError())
    case let .asleep(watchers):
      for watcher in watchers {
        watcher.resume()
      }
    }
  }
}
