import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Points to press on and beside a connector's line, and the checks that keep them honest.
enum ArrowProbe {
  /// The named connector in the scene.
  static func connector(
    _ name: String,
    in scene: DiagramScene,
  ) throws -> SceneConnector {
    try #require(scene.connectors.first { $0.id.rawValue == name })
  }

  /// A point off the middle of each stretch of the line, the distance away square to it, on
  /// both sides; none for a stretch with no length.
  static func beside(
    _ connector: SceneConnector,
    by distance: Double,
  ) -> [Point] {
    zip(connector.points, connector.points.dropFirst()).flatMap { start, end in
      let across = end.x - start.x
      let down = end.y - start.y
      let length = (across * across + down * down).squareRoot()
      guard length > 0 else {
        return [Point]()
      }

      let middle = Point(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2)
      let side = Point(x: -down / length * distance, y: across / length * distance)
      return [
        Point(x: middle.x + side.x, y: middle.y + side.y),
        Point(x: middle.x - side.x, y: middle.y - side.y),
      ]
    }
  }

  /// The shortest distance from the point to any stretch of the line.
  static func distance(
    from point: Point,
    to connector: SceneConnector,
  ) -> Double {
    zip(connector.points, connector.points.dropFirst()).map { start, end in
      let across = end.x - start.x
      let down = end.y - start.y
      let lengthSquared = across * across + down * down
      let along = (point.x - start.x) * across + (point.y - start.y) * down
      let share = lengthSquared > 0 ? min(max(along / lengthSquared, 0), 1) : 0
      let nearX = start.x + share * across - point.x
      let nearY = start.y + share * down - point.y
      return (nearX * nearX + nearY * nearY).squareRoot()
    }.min() ?? .infinity
  }

  /// Whether the point lies on nothing but lines and frames: no note's card, no label's pill
  /// and no shape that is not a frame.
  static func isClear(
    _ point: Point,
    in scene: DiagramScene,
  ) -> Bool {
    let onCard = scene.notes.contains { note in
      note.frame.contains(point)
    }
    let onLabel = scene.connectors.contains { connector in
      connector.label?.frame.contains(point) ?? false
    }
    let onBox = scene.shapes.contains { shape in
      shape.form != .frame && shape.frame.contains(point)
    }
    return !onCard && !onLabel && !onBox
  }

  /// A point on the named connector's line, a quarter, a half or three quarters along one of
  /// its stretches, that lies on nothing but lines and frames.
  static func onLine(
    of name: String,
    in scene: DiagramScene,
  ) throws -> Point {
    let connector = try connector(name, in: scene)
    let spots = zip(connector.points, connector.points.dropFirst()).flatMap { start, end in
      [0.25, 0.5, 0.75].map { share in
        Point(x: start.x + (end.x - start.x) * share, y: start.y + (end.y - start.y) * share)
      }
    }
    return try #require(spots.first { isClear($0, in: scene) })
  }
}
