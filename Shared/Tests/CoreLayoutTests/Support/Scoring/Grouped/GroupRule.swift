/// A rule a placement of boxes and groups can break when it is judged against today's
/// placement of the same boxes and groups.
enum GroupRule: Equatable, Sendable {
  /// A box or group does not lie wholly inside the group that holds it.
  case outsideGroup

  /// A group lies over a box or group that is neither inside it nor holds it.
  case overGroups

  /// A group sits closer than the floor to a box or group that is neither inside it nor
  /// holds it.
  case groupGap

  /// More links with a group at an end run against the flow than in today's placement.
  case groupLinksAgainstFlow

  /// The placement, groups included, takes more than the limit times today's area.
  case area

  /// The boxes that hold nothing break a rule of a plain placement.
  case boxes(LayoutRule)
}
