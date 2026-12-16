import AppKit
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import DiagramFiles
import Foundation
import Testing
@testable import AppUI

/// A window showing a system document's diagram, with an undo manager of the test's own that
/// closes each commit's step as the app's run loop closes each event's, and the diagrams and
/// pointer steps the drop tests use.
@MainActor
struct DropStage {
  let live: LiveDiagram

  /// The document's undo manager.
  let undoManager: StepUndoManager

  /// The window's pasteboard, one of the test's own, never the general one.
  let pasteboard: NSPasteboard

  /// Whether the stage made the pasteboard, and lets it go at the end.
  let ownsPasteboard: Bool

  /// Lets go of the pasteboard the stage made.
  func end() async {
    if ownsPasteboard {
      pasteboard.releaseGlobally()
    }
  }

  /// The bytes the system would write now for the document the window shows: its snapshot,
  /// encoded.
  func saved() throws -> Data {
    let document = try #require(live.document)
    return try DiagramDocument.contents(of: document.snapshot(contentType: .layoutDesignDiagram))
  }

  /// The diagrams committed while the body runs, one for each commit, as the document held them.
  func edits(during body: () async throws -> Void) async throws -> [Diagram] {
    let start = undoManager.committed.count
    try await body()
    return Array(undoManager.committed.dropFirst(start))
  }

  /// The system hands the window a new document object holding the diagram, with the same undo
  /// manager, as it does when it reads the file again after another app changed it, or reverts
  /// it. As the system does, it first removes every step from the undo manager.
  func reload(_ diagram: Diagram) throws {
    let reloaded = try DiagramDocument(data: DiagramFile.encode(diagram))
    undoManager.removeAllActions()
    live.load(reloaded, undoManager: undoManager, isEditable: true)
  }

  /// A window showing the diagram, read by a system document from the diagram's file bytes,
  /// with an undo manager of the test's own. The window uses the pasteboard given, or else one
  /// with a unique name the stage makes and lets go at the end. With `isEditable` false the
  /// system does not let the window change the document.
  static func open(
    _ diagram: Diagram,
    measurer: MockTextMeasurer = MockTextMeasurer(),
    pasteboard: NSPasteboard? = nil,
    isEditable: Bool = true,
  ) async throws -> DropStage {
    let document = try DiagramDocument(data: DiagramFile.encode(diagram))
    let undoManager = StepUndoManager()
    let ownPasteboard = pasteboard ?? NSPasteboard.withUniqueName()
    let live = LiveDiagram(
      diagram: document.diagram,
      measurer: measurer,
      pasteboard: ownPasteboard,
    )
    undoManager.live = live
    live.load(document, undoManager: undoManager, isEditable: isEditable)
    return DropStage(
      live: live,
      undoManager: undoManager,
      pasteboard: ownPasteboard,
      ownsPasteboard: pasteboard == nil,
    )
  }

  static func identifier(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  /// Boxes `a`, `b` and `c`, 100 by 40, with `a` joined to `b`: placed by a person 200
  /// apart in a row, or waiting for the scene to arrange them.
  static func diagram(placed: Bool) throws -> Diagram {
    try Diagram(
      title: "Boxes",
      direction: .down,
      shapes: ["a", "b", "c"].enumerated().map { index, name in
        try DiagramShape(
          id: identifier(name),
          form: .rectangle,
          title: "Box \(name)",
          subtitle: "",
          detail: "",
          icon: nil,
          fill: nil,
          outline: DiagramStroke(color: nil, width: 1, pattern: .solid),
          cornerRadius: 12,
          badge: nil,
          isCrossedOut: false,
          container: nil,
          position: placed
            ? DiagramPosition(point: Point(x: Double(index) * 200, y: 0), isPlacedByPerson: true)
            : nil,
          size: Size(width: 100, height: 40),
          presetName: nil,
        )
      },
      connectors: [
        DiagramConnector(
          id: identifier("a--b"),
          from: identifier("a"),
          to: identifier("b"),
          label: "",
          subtitle: "",
          line: DiagramStroke(color: nil, width: 1, pattern: .solid),
          startHead: nil,
          endHead: .filled,
          badge: nil,
          isCrossedOut: false,
          presetName: nil,
        ),
      ],
      notes: [],
    )
  }

  /// Every shape's frame in the scene, by name.
  static func frames(in scene: DiagramScene) -> [String: Rect] {
    var frames: [String: Rect] = [:]
    for shape in scene.shapes {
      frames[shape.id.rawValue] = shape.frame
    }
    return frames
  }

  /// A move of the named shape to the point.
  static func move(
    _ name: String,
    to point: Point,
    byPerson: Bool,
  ) throws -> DiagramEdit {
    try .move(identifier(name), to: DiagramPosition(point: point, isPlacedByPerson: byPerson))
  }

  /// The middle of the named shape where the window draws it.
  static func middle(
    of name: String,
    in live: LiveDiagram,
  ) throws -> Point {
    try #require(frames(in: live.scene)[name]).center
  }

  static func moved(
    _ point: Point,
    by across: Double,
    _ down: Double,
  ) -> Point {
    Point(x: point.x + across, y: point.y + down)
  }

  /// A press on the named shape and a move by the travel, without letting go.
  static func drag(
    _ name: String,
    by travel: Point,
    in live: LiveDiagram,
  ) throws -> Point {
    let start = try middle(of: name, in: live)
    live.pointer(.pressed(point: start, slop: 3, extending: false))
    let end = moved(start, by: travel.x, travel.y)
    live.pointer(.moved(to: end))
    return end
  }
}
