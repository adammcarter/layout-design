import CoreGeometry
import CoreLayout

extension RouteScore {
  /// Counts the routes of a placement: each box's frame, the links between them, and each
  /// link's route, in the links' order.
  init(
    frames: [Rect],
    links: [SampleLink],
    routes: [Route],
  ) {
    let paths = routes.map { route in
      Stretch.stretches(of: route.points)
    }
    let labels = zip(links, routes).map { link, route in
      Self.label(of: link, on: route)
    }

    self.init(
      throughBoxes: Self.throughBoxes(paths, of: links, between: frames),
      sharedStretches: Self.pairs(of: paths) { stretch, other in
        stretch.runs(along: other)
      },
      labelsOverLabels: labels.indices.reduce(0) { sum, first in
        sum + labels.indices.dropFirst(first + 1).count { second in
          Self.overlap(labels[first], labels[second])
        }
      },
      labelsOverBoxes: labels.reduce(0) { sum, label in
        sum + frames.count { frame in
          Self.overlap(label, frame)
        }
      },
      labelsOverLines: Self.labelsOverLines(labels, paths: paths),
      crossings: Self.pairs(of: paths) { stretch, other in
        stretch.crosses(other)
      },
      bends: routes.reduce(0) { sum, route in
        sum + max(route.points.count - 2, 0)
      },
      length: paths.joined().reduce(0) { sum, stretch in
        sum + abs(stretch.to.x - stretch.from.x) + abs(stretch.to.y - stretch.from.y)
      },
    )
  }

  /// The rectangle a link's label takes, centred on its route's label point; none when the
  /// link has no label.
  static func label(
    of link: SampleLink,
    on route: Route,
  ) -> Rect? {
    guard link.label != .zero else {
      return nil
    }

    return Rect(
      x: route.labelPoint.x - link.label.width / 2,
      y: route.labelPoint.y - link.label.height / 2,
      width: link.label.width,
      height: link.label.height,
    )
  }

  private static func throughBoxes(
    _ paths: [[Stretch]],
    of links: [SampleLink],
    between frames: [Rect],
  ) -> Int {
    zip(links, paths).reduce(0) { sum, routed in
      sum + frames.indices.count { box in
        box != routed.0.from && box != routed.0.to && routed.1.contains { stretch in
          stretch.runs(through: frames[box])
        }
      }
    }
  }

  private static func labelsOverLines(
    _ labels: [Rect?],
    paths: [[Stretch]],
  ) -> Int {
    labels.enumerated().reduce(0) { sum, labelled in
      guard let label = labelled.element else {
        return sum
      }

      return sum + paths.indices.count { other in
        other != labelled.offset && paths[other].contains { stretch in
          stretch.runs(through: label)
        }
      }
    }
  }

  /// How many pairs of paths have a stretch each that meet as asked.
  private static func pairs(
    of paths: [[Stretch]],
    where meet: (Stretch, Stretch) -> Bool,
  ) -> Int {
    paths.indices.reduce(0) { sum, first in
      sum + paths.indices.dropFirst(first + 1).count { second in
        paths[first].contains { stretch in
          paths[second].contains { other in
            meet(stretch, other)
          }
        }
      }
    }
  }

  /// Whether the two rectangles lie over each other by more than rounding.
  private static func overlap(
    _ one: Rect?,
    _ other: Rect?,
  ) -> Bool {
    guard let one, let other else {
      return false
    }

    return one.insetBy(horizontal: Stretch.give, vertical: Stretch.give).intersects(other)
  }
}
