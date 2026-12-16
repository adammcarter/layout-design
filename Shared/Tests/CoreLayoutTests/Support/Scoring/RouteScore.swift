import CoreGeometry

/// How good the routes of a set of links are, counted from plain geometry: each route's
/// corners and the rectangle its label takes, against every box and every other route.
struct RouteScore: Equatable, Sendable {
  /// Routes and boxes where the route runs through the inside of a box that is not one of
  /// its ends, a pair each.
  let throughBoxes: Int

  /// Pairs of routes that lie on the same line for more than a point: one hides the other.
  let sharedStretches: Int

  /// Pairs of labels that lie over each other.
  let labelsOverLabels: Int

  /// Labels and boxes where the label lies over the box, a pair each.
  let labelsOverBoxes: Int

  /// Labels and other links' routes where the label lies over the route, a pair each.
  let labelsOverLines: Int

  /// Pairs of routes that cross.
  let crossings: Int

  /// Every corner of every route.
  let bends: Int

  /// The length of every route.
  let length: Double

  /// Every count of the scores added up.
  static func total(of scores: [RouteScore]) -> RouteScore {
    RouteScore(
      throughBoxes: scores.reduce(0) { $0 + $1.throughBoxes },
      sharedStretches: scores.reduce(0) { $0 + $1.sharedStretches },
      labelsOverLabels: scores.reduce(0) { $0 + $1.labelsOverLabels },
      labelsOverBoxes: scores.reduce(0) { $0 + $1.labelsOverBoxes },
      labelsOverLines: scores.reduce(0) { $0 + $1.labelsOverLines },
      crossings: scores.reduce(0) { $0 + $1.crossings },
      bends: scores.reduce(0) { $0 + $1.bends },
      length: scores.reduce(0) { $0 + $1.length },
    )
  }
}
