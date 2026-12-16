import CoreGeometry

/// How good a placement of boxes and the groups that hold them is, counted from plain
/// geometry. The same count is made of the layout under test and of where today's library
/// puts the same boxes and groups.
struct GroupScore: Equatable, Sendable {
  /// Boxes and groups that do not lie wholly inside the group that holds them.
  let outsideGroup: Int

  /// Pairs of a group and a box or group that is neither inside it nor holds it, that lie
  /// over each other. Ones that only touch do not.
  let overGroups: Int

  /// The smallest gap between a group and a box or group that is neither inside it nor
  /// holds it, across or down, whichever is the wider; below zero when two overlap, and
  /// infinite when there is no such pair.
  let smallestGroupGap: Double

  /// Links with a group at an end whose far end is no further along the flow than their
  /// near end, centre to centre.
  let groupLinksAgainstFlow: Int

  /// The area of the rectangle that holds every box and every group.
  let area: Double

  /// The boxes that hold nothing, scored as a plain placement with the links that join two
  /// of them.
  let boxes: LayoutScore
}
