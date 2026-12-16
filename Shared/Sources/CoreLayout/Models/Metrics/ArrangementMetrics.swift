/// Every number an arrangement uses.
enum ArrangementMetrics {
  /// The gap between two boxes side by side in one rank.
  static let boxGap = 40.0

  /// The gap between one rank and the next, when no label needs more.
  static let rankGap = 40.0

  /// The room a label gets clear at each of its ends, between its link's two ranks.
  static let labelClearance = 16.0

  /// The gap between two rows of labels in one gap between ranks.
  static let labelRowGap = 4.0

  /// Labels nearer than this side by side go in rows of their own.
  static let labelRowSlack = 8.0

  /// The gap between a box and a link passing through its rank.
  static let linkGap = 24.0

  /// The gap between two links passing through one rank side by side.
  static let laneGap = 16.0

  /// The gap between parts that no link joins.
  static let partGap = 64.0

  /// How far across the flow a line of parts inside a group reaches, at most, unless one
  /// part alone reaches further.
  static let groupLineBreadth = 720.0

  /// How much shorter, in all, mirroring a group must make the lines between linked boxes
  /// to be kept when it leaves them crossing as often.
  static let mirrorShortening = 0.5

  /// The longest line of a scope's boxes whose every order is tried when re-ordering a
  /// diagram with groups; a longer line tries only its reversal and each exchange of two
  /// neighbours.
  static let reorderPermutedLine = 5

  /// How many times the scopes of a diagram with groups are swept to re-order their lines,
  /// at most.
  static let reorderSweeps = 10

  /// Re-ordering never brings two boxes of a scope nearer than this, or than they already
  /// were if nearer: the box gap less the half point of give the packing allows.
  static let reorderGapFloor = 39.5

  /// Where in its spare room a line inside a group is tried slid, from the start (0) to the
  /// end (1).
  static let reorderSlideStops = [0.0, 0.25, 0.5, 0.75, 1.0]

  /// The rounding a re-ordered line is allowed past its group's inner range and the gap
  /// floor.
  static let reorderSlack = 0.001

  /// The shape parts are packed towards, and long ranks are wrapped towards: width over
  /// height.
  static let packedShape = 1.6

  /// The most boxes a rank may hold and never be wrapped onto more than one line.
  static let longestUnwrappedRank = 8

  /// The rounding a wrapped line is allowed past the reach it is wrapped at.
  static let wrapSlack = 0.5

  /// How many times the ranks are swept to untangle their links, at most.
  static let orderingSweeps = 24

  /// How many times the ranks are settled across the flow, at most.
  static let spreadingPasses = 200

  /// The ranks are settled once a pass moves nothing further than this.
  static let settledMovement = 0.001

  /// How hard a stretch of a link between two boxes pulls its ends into line.
  static let boxPull = 1.0

  /// How hard a stretch pulls its ends into line when a link passes through a rank at one
  /// end: harder than between boxes, so a link that passes boxes runs straight.
  static let passingPull = 3.0

  /// How hard a stretch pulls its ends into line when a link passes through a rank at both
  /// ends: hardest, so the middle of a long link is the last thing to bend.
  static let straightPull = 8.0

  /// Two ends of a stretch nearer than this across the flow are pulled fully into line.
  static let straightReach = 1.0

  /// How hard a box no link pulls on holds its place.
  static let restingPull = 0.001
}
