import CoreGeometry

/// How good a placement of boxes is, counted from plain geometry. The same count is made of
/// the layout under test and of where today's library puts the same boxes.
struct LayoutScore: Equatable, Sendable {
  /// Pairs of boxes that lie over each other. Boxes that only touch do not.
  let overlaps: Int

  /// Labelled links whose two boxes leave the label less room than it needs.
  let crampedLabels: Int

  /// Pairs of links whose straight lines, centre to centre, cross.
  let crossings: Int

  /// Links whose far end is no further along the flow than their near end.
  let againstFlow: Int

  /// The smallest gap between two boxes, across or down, whichever is the wider; below zero
  /// when two overlap, and infinite with fewer than two boxes.
  let smallestGap: Double

  /// The area of the rectangle that holds every box.
  let area: Double

  /// The length of every link, centre to centre, across plus down.
  let length: Double
}
