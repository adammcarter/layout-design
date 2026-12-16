import CoreGeometry

/// The lines a route may run along on its way round rectangles, and what is in its way.
///
/// A line runs beside every side of every rectangle: a set distance out, or half way to
/// the next rectangle where there is less room than that.
struct RouteGrid {
  /// The rectangles no route runs through.
  private let solids: [Rect]

  /// The same rectangles, grown by how close a route may pass.
  private let walls: [Rect]

  /// The room straight out from each side of each rectangle to the nearest other, four to a
  /// rectangle in the order of `RouteHeading`; infinite where nothing faces that side.
  private let rooms: [Double]

  private let columns: [Double]
  private let rows: [Double]

  init(solids: [Rect]) {
    self.init(
      solids: solids,
      rooms: solids.flatMap { rect in
        RouteHeading.allCases.map { heading in
          Self.room(from: rect, heading: heading, among: solids)
        }
      },
    )
  }

  private init(
    solids: [Rect],
    rooms: [Double],
  ) {
    var columns: [Double] = []
    var rows: [Double] = []
    for (place, rect) in solids.enumerated() {
      for heading in RouteHeading.allCases {
        guard let reach = Self.reach(inRoom: rooms[place * 4 + heading.rawValue]) else {
          continue
        }

        let spot = heading.point(heading.port(of: rect), movedBy: reach)
        if heading.isAcross {
          columns.append(spot.x)
        } else {
          rows.append(spot.y)
        }
      }
    }

    self.solids = solids
    self.rooms = rooms
    walls = solids.map { solid in
      solid.insetBy(horizontal: -RouteMetrics.skin, vertical: -RouteMetrics.skin)
    }
    self.columns = columns
    self.rows = rows
  }

  /// The grid round these rectangles and more: the same as one made round all of them, with
  /// the room beside these rectangles worked out again only against the ones added.
  func adding(_ added: [Rect]) -> RouteGrid {
    guard !added.isEmpty else {
      return self
    }

    let all = solids + added
    var rooms = rooms
    for (place, rect) in solids.enumerated() {
      for heading in RouteHeading.allCases {
        rooms[place * 4 + heading.rawValue] = min(
          rooms[place * 4 + heading.rawValue],
          Self.room(from: rect, heading: heading, among: added),
        )
      }
    }
    for rect in added {
      for heading in RouteHeading.allCases {
        rooms.append(Self.room(from: rect, heading: heading, among: all))
      }
    }

    return RouteGrid(solids: all, rooms: rooms)
  }

  /// Every line across and down, in order, with the lines that reach the middles of the
  /// sides of the rectangles a route runs between.
  func lines(reaching ends: [Rect]) -> (columns: [Double], rows: [Double]) {
    var ownColumns: [Double] = []
    var ownRows: [Double] = []
    for rect in ends {
      for heading in RouteHeading.allCases {
        guard let reach = reach(from: rect, heading: heading) else {
          continue
        }

        let spot = heading.point(heading.port(of: rect), movedBy: reach)
        if heading.isAcross {
          ownColumns.append(spot.x)
        } else {
          ownRows.append(spot.y)
        }
      }
    }

    return (
      columns: Self.inOrder(columns + ownColumns + ends.map(\.center.x)),
      rows: Self.inOrder(rows + ownRows + ends.map(\.center.y)),
    )
  }

  /// How far out from a side of the rectangle a route joins the lines; none when another
  /// rectangle is too close to that side.
  func reach(
    from rect: Rect,
    heading: RouteHeading,
  ) -> Double? {
    Self.reach(inRoom: Self.room(from: rect, heading: heading, among: solids))
  }

  /// The grown rectangles whose inside a line across at that height passes through.
  func walls(acrossAt y: Double) -> [Rect] {
    walls.filter { wall in
      wall.minY < y && y < wall.maxY
    }
  }

  /// The grown rectangles whose inside a line down at that place passes through.
  func walls(downAt x: Double) -> [Rect] {
    walls.filter { wall in
      wall.minX < x && x < wall.maxX
    }
  }

  private static func room(
    from rect: Rect,
    heading: RouteHeading,
    among solids: [Rect],
  ) -> Double {
    var room = Double.infinity
    for solid in solids {
      if let gap = heading.gap(from: rect, to: solid) {
        room = min(room, gap)
      }
    }

    return room
  }

  private static func reach(inRoom room: Double) -> Double? {
    let reach = min(RouteMetrics.roundReach, room / 2)
    return reach >= RouteMetrics.narrowestReach ? reach : nil
  }

  /// The numbers in order, each once.
  private static func inOrder(_ numbers: [Double]) -> [Double] {
    var ordered: [Double] = []
    for number in numbers.sorted() where ordered.last != number {
      ordered.append(number)
    }

    return ordered
  }
}
