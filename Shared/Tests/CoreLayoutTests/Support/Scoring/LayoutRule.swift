/// A rule a placement of boxes can break when it is judged against today's placement of the
/// same boxes.
enum LayoutRule: Equatable, Sendable {
  /// Two boxes lie over each other.
  case overlaps

  /// A label has less room between its two boxes than it needs.
  case crampedLabels

  /// Two boxes sit closer than the floor.
  case smallestGap

  /// More links cross than in today's placement.
  case crossings

  /// More links run against the flow than in today's placement.
  case againstFlow

  /// The placement takes more than the limit times today's area.
  case area

  /// The links are longer than the limit times today's.
  case length
}
