import CoreBehaviour
import CoreGeometry
import Synchronization

/// Measures every text as 7 points a character and 16 high, and counts how often it is
/// asked: a scene measures its texts each time it is worked out.
final class MockTextMeasurer: TextMeasuring, Sendable {
  private let count = Mutex(0)

  /// How many texts it has measured.
  var timesMeasured: Int {
    count.withLock { count in
      count
    }
  }

  func size(
    of text: String,
    role _: TextRole,
  ) -> Size {
    count.withLock { count in
      count += 1
    }
    return Size(width: Double(text.count) * 7, height: 16)
  }
}
