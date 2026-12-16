import CoreGeometry

/// A cubic Bézier timing curve from (0, 0) to (1, 1) through two control points, as Core
/// Animation's timing functions are: it maps how far along in time a motion is to how far along
/// its change is, both from 0 to 1. Pure sums, so the canvas can play one plain clock.
public struct TimingCurve: Equatable, Sendable {
  /// Fast at first, slowing to rest: Core Animation's ease-out.
  public static let easeOut = TimingCurve(
    first: Point(x: 0, y: 0),
    second: Point(x: 0.58, y: 1),
  )

  /// Slow at first and slow to rest, fastest in the middle: Core Animation's ease-in-ease-out.
  public static let easeInEaseOut = TimingCurve(
    first: Point(x: 0.42, y: 0),
    second: Point(x: 0.58, y: 1),
  )

  /// Slow at first, leaving fast: Core Animation's ease-in.
  public static let easeIn = TimingCurve(
    first: Point(x: 0.42, y: 0),
    second: Point(x: 1, y: 1),
  )

  /// The first control point, after the start at (0, 0).
  public let first: Point

  /// The second control point, before the end at (1, 1).
  public let second: Point

  /// A curve through the two control points, each with x from 0 to 1.
  public init(
    first: Point,
    second: Point,
  ) {
    self.first = first
    self.second = second
  }

  /// How far along its change a motion is at the part of its time, from 0 to 1; a time before
  /// the start holds at 0, and one past the end at 1.
  public func value(at time: Double) -> Double {
    guard time > 0 else {
      return 0
    }
    guard time < 1 else {
      return 1
    }

    // The curve's x grows with its parameter, so halving the range finds the parameter whose x
    // is the time; sixty halvings leave it well under a millionth out.
    var low = 0.0
    var high = 1.0
    for _ in 0 ..< 60 {
      let middle = (low + high) / 2
      if Self.coordinate(at: middle, first.x, second.x) < time {
        low = middle
      } else {
        high = middle
      }
    }
    return Self.coordinate(at: (low + high) / 2, first.y, second.y)
  }

  /// One coordinate of the curve at its parameter, from the coordinate of each control point.
  private static func coordinate(
    at parameter: Double,
    _ first: Double,
    _ second: Double,
  ) -> Double {
    let rest = 1 - parameter
    return 3 * rest * rest * parameter * first
      + 3 * rest * parameter * parameter * second
      + parameter * parameter * parameter
  }
}
