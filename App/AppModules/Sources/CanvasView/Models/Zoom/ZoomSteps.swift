import CoreGraphics

/// The stops the zoom buttons and the zoom commands move between. A pinch can rest anywhere
/// from the smallest to the largest.
enum ZoomSteps {
  static let smallest: CGFloat = 0.1
  static let largest: CGFloat = 4

  /// Every stop, from the smallest zoom to the largest.
  static let all: [CGFloat] = [smallest, 0.25, 0.5, 0.75, 1, 1.25, 1.5, 2, 3, largest]

  /// How near a stop counts as on it, so a zoom a hair under 100% steps on to 125%.
  private static let hair: CGFloat = 0.001

  /// The first stop above the zoom, or none at the largest.
  static func next(above zoom: CGFloat) -> CGFloat? {
    all.first { $0 > zoom + hair }
  }

  /// The last stop below the zoom, or none at the smallest.
  static func next(below zoom: CGFloat) -> CGFloat? {
    all.last { $0 < zoom - hair }
  }

  /// The stop the zoom is on, or none when it rests between two.
  static func stop(at zoom: CGFloat) -> CGFloat? {
    all.first { stop in
      abs(stop - zoom) <= hair
    }
  }
}
