import Synchronization

/// A clock whose time moves only when a test steps it. Nothing may sleep on it: get_picture only
/// reads the time.
final class SteppingClock: Clock {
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

  private let current = Mutex(Instant(offset: .zero))

  var now: Instant {
    current.withLock { $0 }
  }

  var minimumResolution: Duration {
    .zero
  }

  func sleep(
    until _: Instant,
    tolerance _: Duration?,
  ) async throws {
    throw CancellationError()
  }

  func advance(by duration: Duration) {
    current.withLock { now in
      now = now.advanced(by: duration)
    }
  }
}
