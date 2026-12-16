import CoreDiagram
import CoreGeometry

/// What a drag of shapes and figures clicks into line with: the frame round every shape and figure
/// card it moves, and the frames of the shapes it may line up with, all as they were at the press.
/// Across, the left, middle and right of the moving frame are matched against the same three lines
/// of every target, and down its top, middle and bottom; each axis on its own. An axis no target's
/// line is near lands on the grid, when the rules have one (`SnapRules`).
struct DragSnap: Equatable, Sendable {
  /// One of the lines of the moving frame matched against one line of a target.
  private struct Match {
    /// How far the moved line is from the target's line.
    let gap: Double

    /// How far the moving frame is from where it was at the press, once in line.
    let change: Double

    /// How many of the two lines are middles.
    let middles: Int

    /// The target's place among the targets.
    let target: Int

    /// The moving line's and the target line's places among start, middle and end.
    let lines: (moving: Int, target: Int)

    /// Where the target's line lies along the axis.
    let coordinate: Double

    /// Whether this match wins over the other: the smaller gap, then the smaller change,
    /// then fewer middles, then the earlier target, then the earlier lines.
    func wins(over other: Match) -> Bool {
      (abs(gap), abs(change), middles, target, lines.moving, lines.target)
        < (
          abs(other.gap),
          abs(other.change),
          other.middles,
          other.target,
          other.lines.moving,
          other.lines.target,
        )
    }
  }

  /// The frame round every shape and figure card the drag moves, at the press; nil when it moves
  /// neither.
  let moving: Rect?

  /// The frames, at the press, of every shape the drag does not move and that holds none of
  /// the shapes it moves, in the diagram's order.
  let targets: [Rect]

  /// What the drag clicks into: other shapes' lines, the grid, both or neither.
  let rules: SnapRules

  /// What a drag of the items clicks into line with, from every shape's frame and every figure's
  /// card in the scene of the diagram at the press. A shape moves when it, or a frame holding it at
  /// any depth, is dragged; a figure when it is dragged.
  init(
    dragging dragged: Set<ItemIdentifier>,
    on scene: DiagramScene,
    of diagram: Diagram,
    rules: SnapRules,
  ) {
    self.rules = rules
    let frames = Dictionary(
      scene.shapes.map { shape in
        (shape.id, shape.frame)
      },
      uniquingKeysWith: { first, _ in first },
    )
    let nesting = ShapeNesting(diagram.shapes)
    let carried = diagram.shapes.map(\.id).filter { shape in
      frames[shape] != nil && !nesting.holders(of: shape).isDisjoint(with: dragged)
    }
    let holding = carried.reduce(into: Set<ItemIdentifier>()) { holding, shape in
      holding.formUnion(nesting.holders(of: shape))
    }

    let cards = scene.figures.filter { figure in
      dragged.contains(figure.id)
    }.map(\.frame)
    var moving: Rect?
    for frame in carried.compactMap({ frames[$0] }) + cards {
      moving = moving?.union(frame) ?? frame
    }
    self.moving = moving
    targets = diagram.shapes.compactMap { shape in
      holding.contains(shape.id) ? nil : frames[shape.id]
    }
  }

  /// The travel with each axis clicked into line, and a guide for each axis that is in line with
  /// a target. While the rules snap to boxes, of all pairs of a moving line and a target's line,
  /// the nearest pair whose gap is within the reach puts the two exactly in line. A tie goes to
  /// the smaller change from the press, then to an edge over a middle, then to the earlier target.
  /// An axis with no such pair, while the rules have a grid, puts the moving frame's start (its
  /// left or top) on the nearest multiple of the grid's step, half a step away from zero; there is
  /// no guide for that. Otherwise the axis keeps the travel. With no moving frame, the travel as it
  /// is and no guides.
  func snapped(
    _ travel: Point,
    reach: Double,
  ) -> (travel: Point, guides: [SceneGuide]) {
    guard let moving else {
      return (travel, [])
    }

    let across = rules.snapsToBoxes
      ? Self.match(
        Self.lines(moving.minX, moving.maxX),
        travel: travel.x,
        against: targets.map { target in
          Self.lines(target.minX, target.maxX)
        },
        reach: reach,
      )
      : nil
    let down = rules.snapsToBoxes
      ? Self.match(
        Self.lines(moving.minY, moving.maxY),
        travel: travel.y,
        against: targets.map { target in
          Self.lines(target.minY, target.maxY)
        },
        reach: reach,
      )
      : nil
    let snapped = Point(
      x: across?.change ?? onGrid(moving.minX, travel: travel.x),
      y: down?.change ?? onGrid(moving.minY, travel: travel.y),
    )
    let moved = moving.offsetBy(horizontal: snapped.x, vertical: snapped.y)
    return (snapped, guides(across: across, down: down, moved: moved))
  }

  /// The travel that puts the start on the nearest multiple of the grid's step, or the travel as
  /// it is with no grid, or one whose step is not a positive number.
  private func onGrid(
    _ start: Double,
    travel: Double,
  ) -> Double {
    guard let step = rules.grid?.step, step.isFinite, step > 0 else {
      return travel
    }

    return ((start + travel) / step).rounded() * step - start
  }

  /// A guide along each matched line, across the moved frame and the target's.
  private func guides(
    across: Match?,
    down: Match?,
    moved: Rect,
  ) -> [SceneGuide] {
    var guides: [SceneGuide] = []
    if let across {
      let target = targets[across.target]
      guides.append(
        SceneGuide(
          start: Point(x: across.coordinate, y: min(moved.minY, target.minY)),
          end: Point(x: across.coordinate, y: max(moved.maxY, target.maxY)),
        ),
      )
    }
    if let down {
      let target = targets[down.target]
      guides.append(
        SceneGuide(
          start: Point(x: min(moved.minX, target.minX), y: down.coordinate),
          end: Point(x: max(moved.maxX, target.maxX), y: down.coordinate),
        ),
      )
    }
    return guides
  }

  /// The start, middle and end of a stretch along one axis.
  private static func lines(
    _ start: Double,
    _ end: Double,
  ) -> [Double] {
    [start, (start + end) / 2, end]
  }

  /// The best match along one axis within the reach, if any.
  private static func match(
    _ moving: [Double],
    travel: Double,
    against targets: [[Double]],
    reach: Double,
  ) -> Match? {
    var best: Match?
    for (target, targetLines) in targets.enumerated() {
      for (movingIndex, movingLine) in moving.enumerated() {
        for (targetIndex, targetLine) in targetLines.enumerated() {
          let match = Match(
            gap: targetLine - (movingLine + travel),
            change: targetLine - movingLine,
            middles: (movingIndex == 1 ? 1 : 0) + (targetIndex == 1 ? 1 : 0),
            target: target,
            lines: (movingIndex, targetIndex),
            coordinate: targetLine,
          )
          let isBetter = best.map { other in
            match.wins(over: other)
          } ?? true
          if isBetter {
            best = match
          }
        }
      }
    }
    guard let best, abs(best.gap) <= reach else {
      return nil
    }

    return best
  }
}
