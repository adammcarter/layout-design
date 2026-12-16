/// Every number a route uses.
enum RouteMetrics {
  /// How far apart routes that join the same two rectangles run.
  static let laneGap = 16.0

  /// How close to a rectangle's corner a route may leave or arrive.
  static let cornerClearance = 8.0

  /// Ends closer than this across the route are joined by one straight stretch.
  static let straightTolerance = 0.5

  /// How far a loop reaches out from its rectangle.
  static let loopReach = 24.0

  /// How far from the corner a loop leaves and comes back.
  static let loopInset = 24.0

  /// How far from a rectangle a route on its way round runs, where there is that much room;
  /// half way to the next rectangle where there is less.
  static let roundReach = 24.0

  /// The least room beside a rectangle that a route on its way round runs in.
  static let narrowestReach = 2.0

  /// How close to a rectangle a route on its way round may pass.
  static let skin = 1.0

  /// How much longer a way round may be to save one bend.
  static let bendCost = 48.0

  /// How many steps a search for a way round takes before it gives up.
  static let searchLimit = 40000

  /// How far from a rectangle a route that is moved off another route's line stays, where
  /// there is room.
  static let lineClearance = 8.0

  /// How many times routes are moved apart, across and then down, before it is left there.
  static let spreadingRounds = 8

  /// Stretches closer than this are on one line, and one that moves less than this has
  /// not moved.
  static let spreadingTolerance = 0.01

  /// How much of a line two stretches share before they are moved apart.
  static let sharedLength = 1.0

  /// How far apart the spots along a route are that a label is tried at.
  static let labelStep = 8.0

  /// How far past a rectangle's side the middle of the other must lie for a route with one
  /// corner to leave or reach that side.
  static let cornerReach = 16.0

  /// How far from the end of a stretch a label stays, where the stretch is long enough.
  static let labelInset = 4.0

  /// The room a label keeps from another label.
  static let labelGap = 4.0

  /// The room a label keeps from the edge of a group, outside or inside it.
  static let labelBorderGap = 4.0

  /// How far above a group's top edge, and how far below it, the strip its title sits in
  /// reaches; a label keeps off that strip.
  static let labelTitleStrip = (above: 12.0, below: 24.0)

  /// How far above a group a label slid off its edge keeps clear, leaving the room where a
  /// note on the group sits.
  static let groupNoteRoom = 120.0

  /// How far from the ends of its own route a label stays, where it can.
  static let labelEndClearance = 10.0

  /// What a spot for a label costs for each thing the label would lie over there. The
  /// order is what matters: another label, a rectangle, another route's line, an end of
  /// its own route, a corner of its own route.
  static let labelOverLabelCost = 1000.0
  static let labelOverBoxCost = 400.0
  static let labelOverLineCost = 60.0
  static let labelOverEndCost = 30.0
  static let labelOverCornerCost = 10.0

  /// What each point of distance from where a label started costs: of two spots as clear,
  /// the nearer wins.
  static let labelDistanceCost = 0.05
}
