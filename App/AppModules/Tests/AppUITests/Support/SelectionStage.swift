import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CorePresets
import Testing
@testable import AppUI

/// The diagrams the selection bar's tests work on.
@MainActor
enum SelectionStage {
  /// A shape made from the preset with the id and title, placed by a person at the point with
  /// the size when given, in the container.
  static func shape(
    _ preset: ShapePreset,
    _ id: String,
    title: String,
    at point: Point? = nil,
    size: Size? = nil,
    in container: String? = nil,
  ) throws -> DiagramShape {
    var shape = try preset.makeShape(
      id: DropStage.identifier(id),
      title: title,
      subtitle: "",
      detail: "",
      container: container.map(DropStage.identifier),
    )
    shape.position = point.map { point in
      DiagramPosition(point: point, isPlacedByPerson: true)
    }
    shape.size = size
    return shape
  }

  /// A sized group `g` holding `api`, a Service showing the Changed status, and `oval`, a plain
  /// ellipse, joined by `api--oval`; outside it `words`, a text, and `plain`, a rectangle with
  /// no preset; and `note-1` on `api`. Everything placed by a person.
  static func placed() throws -> Diagram {
    var api = try shape(
      .service,
      "api",
      title: "Service",
      at: Point(x: 40, y: 80),
      size: Size(width: 160, height: 60),
      in: "g",
    )
    BadgePreset.changed.apply(to: &api)
    return try Diagram(
      title: "Selection",
      direction: .right,
      shapes: [
        shape(
          .group,
          "g",
          title: "Group",
          at: Point(x: 0, y: 0),
          size: Size(width: 500, height: 300),
        ),
        api,
        shape(
          .ellipse,
          "oval",
          title: "",
          at: Point(x: 300, y: 80),
          size: Size(width: 120, height: 60),
          in: "g",
        ),
        shape(.text, "words", title: "Words", at: Point(x: 700, y: 100)),
        plain(),
      ],
      connectors: [arrow(from: "api", to: "oval")],
      notes: [
        DiagramNote(
          id: DropStage.identifier("note-1"),
          text: "On the service",
          pinnedTo: DropStage.identifier("api"),
          position: DiagramPosition(point: Point(x: 40, y: 200), isPlacedByPerson: true),
        ),
      ],
    )
  }

  /// `plain`, a rectangle 100 by 40 at (700, 320) that remembers no preset.
  private static func plain() throws -> DiagramShape {
    try DiagramShape(
      id: DropStage.identifier("plain"),
      form: .rectangle,
      title: "Plain",
      subtitle: "",
      detail: "",
      icon: nil,
      fill: nil,
      outline: DiagramStroke(color: nil, width: 1, pattern: .solid),
      cornerRadius: 0,
      badge: nil,
      isCrossedOut: false,
      container: nil,
      position: DiagramPosition(point: Point(x: 700, y: 320), isPlacedByPerson: true),
      size: Size(width: 100, height: 40),
      presetName: nil,
    )
  }

  /// A plain arrow from the one named shape to the other.
  private static func arrow(
    from: String,
    to: String,
  ) throws -> DiagramConnector {
    try ConnectorPreset.plain.makeConnector(
      id: DropStage.identifier("\(from)--\(to)"),
      from: DropStage.identifier(from),
      to: DropStage.identifier(to),
      label: "",
      subtitle: "",
    )
  }

  /// `api`, a Service, `oval`, a plain ellipse, and `worker`, a Component, joined by
  /// `api--oval`, with `note-1` on `oval`: nothing placed or sized, so the scene arranges it.
  static func unplaced() throws -> Diagram {
    try Diagram(
      title: "Never dragged",
      direction: .down,
      shapes: [
        shape(.service, "api", title: "Service"),
        shape(.ellipse, "oval", title: "Oval"),
        shape(.component, "worker", title: "Worker"),
      ],
      connectors: [arrow(from: "api", to: "oval")],
      notes: [
        DiagramNote(
          id: DropStage.identifier("note-1"),
          text: "On the oval",
          pinnedTo: DropStage.identifier("oval"),
          position: nil,
        ),
      ],
    )
  }

  /// The named shape of the diagram.
  static func shape(
    _ name: String,
    in diagram: Diagram,
  ) throws -> DiagramShape {
    try #require(diagram.shapes.first { $0.id.rawValue == name })
  }

  /// Takes a step of the selection bar or the Arrange menu: `a` given the ellipse's look, or the
  /// New status, through the window's diagram; any other step as `ArrangeStage.take` takes it.
  static func take(
    _ name: CanvasHistory.StepName,
    in live: LiveDiagram,
  ) async throws {
    switch name {
    case .changeKind:
      try ArrangeStage.select(["a"], in: live)
      live.changeKind(to: .ellipse)
    case .changeStatus:
      try ArrangeStage.select(["a"], in: live)
      live.changeStatus(to: .new)
    default:
      try await ArrangeStage.take(name, in: live)
    }
  }
}
