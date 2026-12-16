import CanvasView
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import AppUI

/// Every change from outside that makes the diagram differ, while nothing is under way, is
/// handed to the window with what it added, for the canvas to reveal; nothing else is.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramRevealingTests {
  private typealias Undo = LiveDiagramUndoTests

  private static func box(
    _ name: String,
    at point: Point = Point(x: 1500, y: 0),
  ) throws -> DiagramShape {
    try DiagramShape(
      id: DropStage.identifier(name),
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
      position: DiagramPosition(point: point, isPlacedByPerson: true),
      size: Size(width: 100, height: 40),
      presetName: nil,
    )
  }

  private static func note(_ name: String) throws -> DiagramNote {
    try DiagramNote(
      id: DropStage.identifier(name),
      text: "Added elsewhere",
      pinnedTo: nil,
      position: DiagramPosition(point: Point(x: 0, y: 900), isPlacedByPerson: true),
    )
  }

  private static func identifiers(_ names: [String]) throws -> Set<ItemIdentifier> {
    try Set(names.map(DropStage.identifier))
  }

  /// Changes from outside that add no shape and no note.
  nonisolated static let quiet: [(String, @Sendable () throws -> [DiagramEdit])] = [
    ("a new title", {
      [.setTitle("Saved elsewhere")]
    }),
    ("a removed box", {
      try [.remove(ItemIdentifier(validating: "c"))]
    }),
    ("a moved box", {
      try [.move(
        ItemIdentifier(validating: "a"),
        to: DiagramPosition(point: Point(x: 2000, y: 0), isPlacedByPerson: true),
      )]
    }),
    ("only an arrow added", {
      try [.addConnector(DiagramConnector(
        id: ItemIdentifier(validating: "b--c"),
        from: ItemIdentifier(validating: "b"),
        to: ItemIdentifier(validating: "c"),
        label: "",
        subtitle: "",
        line: DiagramStroke(color: nil, width: 1, pattern: .solid),
        startHead: nil,
        endHead: .filled,
        badge: nil,
        isCrossedOut: false,
        presetName: nil,
      ))]
    }),
  ]

  @Test
  func `a reload that adds a box and a note asks to reveal exactly them, once`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let changed = try live.diagram.applying([.addShape(Self.box("new")), .addNote(Self.note("n"))])

    try stage.reload(changed)

    let asked = try #require(live.outsideChange)
    #expect(try asked.items == Self.identifiers(["new", "n"]))
    try stage.reload(changed)
    #expect(live.outsideChange == asked)
    await stage.end()
  }

  private static func arrow(
    from start: String,
    to end: String,
  ) throws -> DiagramConnector {
    try DiagramConnector(
      id: DropStage.identifier("\(start)--\(end)"),
      from: DropStage.identifier(start),
      to: DropStage.identifier(end),
      label: "",
      subtitle: "",
      line: DiagramStroke(color: nil, width: 1, pattern: .solid),
      startHead: nil,
      endHead: .filled,
      badge: nil,
      isCrossedOut: false,
      presetName: nil,
    )
  }

  private static func note(
    _ name: String,
    pinnedTo target: String,
  ) throws -> DiagramNote {
    try DiagramNote(
      id: DropStage.identifier(name),
      text: "Pinned",
      pinnedTo: DropStage.identifier(target),
      position: nil,
    )
  }

  @Test
  func `an added box brings with it the arrows that end on it and the notes pinned to them`(
  ) async throws {
    let kept = try DiagramNote(
      id: DropStage.identifier("kept"),
      text: "Here before",
      pinnedTo: nil,
      position: DiagramPosition(point: Point(x: 0, y: 900), isPlacedByPerson: true),
    )
    let inFile = try DropStage.diagram(placed: true).applying([.addNote(kept)])
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    var moved = kept
    moved.pinnedTo = try DropStage.identifier("a--new")
    let changed = try live.diagram.applying([
      .addShape(Self.box("new")),
      .addConnector(Self.arrow(from: "a", to: "new")),
      .addConnector(Self.arrow(from: "b", to: "c")),
      .addNote(Self.note("on-box", pinnedTo: "new")),
      .addNote(Self.note("on-arrow", pinnedTo: "a--new")),
      .addNote(Self.note("on-old", pinnedTo: "b--c")),
      .changeNote(moved),
    ])

    try stage.reload(changed)

    let asked = try #require(live.outsideChange)
    #expect(try asked.items == Self.identifiers(["new", "on-box", "on-arrow", "on-old"]))
    #expect(try asked.arriving == Self.identifiers([
      "new", "a--new", "on-box", "on-arrow", "on-old", "kept",
    ]))
    await stage.end()
  }

  @Test
  func `a reload that adds a figure asks to reveal it, and it arrives`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let figure = try MermaidSample.figure("fig", at: Point(x: 1500, y: 0))

    try stage.reload(live.diagram.applying([.addFigure(figure)]))

    let asked = try #require(live.outsideChange)
    #expect(asked.items == [figure.id])
    #expect(asked.arriving == [figure.id])
    await stage.end()
  }

  @Test
  func `a reload that asks carries the difference it was made from`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let before = live.diagram
    let changed = try before.applying([
      .addShape(Self.box("new")),
      .setTitle("Saved elsewhere"),
      .remove(ItemIdentifier(validating: "c")),
    ])

    try stage.reload(changed)

    let asked = try #require(live.outsideChange)
    #expect(asked.difference == DiagramDifference(from: before, to: live.diagram))
    #expect(try asked.difference.shapes.added.map(\.id) == [DropStage.identifier("new")])
    #expect(try asked.difference.shapes.removed.map(\.id) == [DropStage.identifier("c")])
    await stage.end()
  }

  @Test
  func `the same items added again by a later reload ask again`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let plain = live.diagram
    let added = try plain.applying([.addShape(Self.box("new"))])
    try stage.reload(added)
    let first = try #require(live.outsideChange)
    try stage.reload(plain)

    try stage.reload(added)

    let second = try #require(live.outsideChange)
    #expect(second.items == first.items)
    #expect(second != first)
    await stage.end()
  }

  @Test(arguments: quiet)
  func `a reload that adds no shape and no note is handed over with nothing to reveal`(
    name _: String,
    edits: @Sendable () throws -> [DiagramEdit],
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let before = stage.live.diagram

    try stage.reload(before.applying(edits()))

    #expect(stage.live.history.undoNames == [.outsideChange])
    let handed = try #require(stage.live.outsideChange)
    #expect(handed.items.isEmpty)
    #expect(handed.arriving.isEmpty)
    #expect(handed.difference == DiagramDifference(from: before, to: stage.live.diagram))
    await stage.end()
  }

  /// What the system hands the window when it reads the file again, from the diagram shown:
  /// another app's save, Revert to the file on disk after the person's own edit, and Restore of
  /// an older version.
  nonisolated static let rereads: [(String, @MainActor @Sendable (LiveDiagram) throws -> Diagram)] =
    [
      ("another app's save", { live in
        try live.diagram.applying([.addShape(box("new", at: Point(x: 0, y: 300)))])
      }),
      ("Revert", { live in
        let onDisk = live.diagram
        try LiveDiagramDocumentTests.delete(["c"], in: live)
        return onDisk
      }),
      ("Restore", { live in
        try live.diagram.applying([
          .remove(ItemIdentifier(validating: "c")),
          .setTitle("Older"),
        ])
      }),
    ]

  @Test(arguments: rereads)
  func `another app's save, Revert and Restore are each handed over as one change`(
    name _: String,
    reread: @MainActor @Sendable (LiveDiagram) throws -> Diagram,
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let after = try reread(live)
    let before = live.diagram

    try stage.reload(after)

    let handed = try #require(live.outsideChange)
    #expect(handed == OutsideChange(number: 1, from: before, to: live.diagram))
    let shown = live.diagram
    try stage.reload(before)
    #expect(live.outsideChange == OutsideChange(number: 2, from: shown, to: live.diagram))
    await stage.end()
  }

  @Test
  func `a reload with the same diagram asks nothing`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))

    try stage.reload(stage.live.diagram)

    #expect(stage.live.outsideChange == nil)
    await stage.end()
  }

  @Test
  func `a reload during a drag asks nothing, then or at the drop`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let end = try DropStage.drag("a", by: Point(x: 40, y: 30), in: live)
    try #require(live.isBusy)

    try stage.reload(live.diagram.applying([.addShape(Self.box("new"))]))
    #expect(live.outsideChange == nil)
    live.pointer(.released(point: end))

    #expect(live.outsideChange == nil)
    await stage.end()
  }

  @Test
  func `the person's own add, undo and redo ask nothing`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live

    try live.commit([.addShape(Self.box("new"))], as: .insert)
    try LiveDiagramDocumentTests.delete(["c"], in: live)
    Undo.undo(live)
    Undo.undo(live)
    Undo.redo(live)

    #expect(live.history.undoNames == [.insert])
    #expect(live.outsideChange == nil)
    await stage.end()
  }

  @Test
  func `the first load asks nothing`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))

    #expect(stage.live.outsideChange == nil)
    await stage.end()
  }
}
