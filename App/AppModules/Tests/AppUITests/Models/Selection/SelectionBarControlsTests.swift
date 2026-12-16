import AppKit
import CoreDiagram
import CoreGeometry
import CorePresets
import Testing
@testable import AppUI

/// The one table of the selection bar's controls, by what is selected: Kind for exactly one
/// kind box or plain shape, Status while any shape or arrow is selected, Add a note for exactly
/// one shape or arrow, Connect for exactly one shape, Delete always, and a divider between what
/// the selection is and what can be done to it when both are there.
@MainActor
struct SelectionBarControlsTests {
  /// The seven kinds a kind box can become: the eight kinds of the Insert menu less Group.
  private nonisolated static let kinds: [ShapePreset] = [
    .person,
    .client,
    .service,
    .datastore,
    .queue,
    .external,
    .component,
  ]

  /// The four plain shapes, as the Insert menu's Shape submenu has them.
  private nonisolated static let shapes: [ShapePreset] = [.rectangle, .rounded, .ellipse, .diamond]

  /// The buttons a single shape gets after the divider.
  private nonisolated static let shapeButtons: [SelectionBarItem] = [
    .action(.addNote),
    .action(.connect),
    .action(.delete),
  ]

  /// The controls for the named items of `SelectionStage.placed()`.
  private static func controls(_ names: [String]) throws -> SelectionBarControls? {
    try SelectionBarControls(
      selection: Set(names.map(DropStage.identifier)),
      in: SelectionStage.placed(),
    )
  }

  /// The controls for a diagram holding only the shape, selected.
  private static func controls(only shape: DiagramShape) throws -> SelectionBarControls? {
    try SelectionBarControls(
      selection: [shape.id],
      in: Diagram(title: "One", direction: .down, shapes: [shape], connectors: [], notes: []),
    )
  }

  // MARK: The table

  /// A selection of `SelectionStage.placed()` and the controls it gets.
  struct Row: CustomTestStringConvertible, Sendable {
    let names: [String]
    let items: [SelectionBarItem]
    let what: String

    var testDescription: String {
      what
    }
  }

  nonisolated static let rows: [Row] = [
    Row(
      names: ["api"],
      items: [
        .kind(choices: kinds, current: .service),
        .status(current: .changed, isShared: true),
        .divider,
      ]
        + shapeButtons,
      what: "a kind box",
    ),
    Row(
      names: ["oval"],
      items: [
        .kind(choices: shapes, current: .ellipse),
        .status(current: nil, isShared: true),
        .divider,
      ]
        + shapeButtons,
      what: "a plain shape",
    ),
    Row(
      names: ["plain"],
      items: [.kind(choices: shapes, current: nil), .status(current: nil, isShared: true), .divider]
        + shapeButtons,
      what: "a shape with no preset",
    ),
    Row(
      names: ["g"],
      items: [.status(current: nil, isShared: true), .divider] + shapeButtons,
      what: "a group",
    ),
    Row(
      names: ["words"],
      items: [.status(current: nil, isShared: true), .divider] + shapeButtons,
      what: "a text",
    ),
    Row(
      names: ["api--oval"],
      items: [.status(current: nil, isShared: true), .divider, .action(.addNote), .action(.delete)],
      what: "an arrow",
    ),
    Row(names: ["note-1"], items: [.action(.delete)], what: "a note"),
    Row(
      names: ["api", "oval"],
      items: [.status(current: nil, isShared: false), .divider, .action(.delete)],
      what: "two boxes with different statuses",
    ),
    Row(
      names: ["oval", "words", "api--oval"],
      items: [.status(current: nil, isShared: true), .divider, .action(.delete)],
      what: "two shapes and an arrow sharing no status",
    ),
    Row(
      names: ["api", "note-1"],
      items: [.status(current: .changed, isShared: true), .divider, .action(.delete)],
      what: "a box and a note, the note carrying no status",
    ),
  ]

  @Test(arguments: rows)
  func `each selection gets its controls, in order`(row: Row) throws {
    let controls = try #require(try Self.controls(row.names))

    #expect(controls.items == row.items)
  }

  @Test
  func `nothing selected, or nothing the diagram has, gets no controls`() throws {
    #expect(try Self.controls([]) == nil)
    #expect(try Self.controls(["gone"]) == nil)
  }

  @Test
  func `a status every selected shape and arrow shares is ticked, whatever a note shows`() throws {
    var diagram = try SelectionStage.placed()
    var oval = try SelectionStage.shape("oval", in: diagram)
    BadgePreset.changed.apply(to: &oval)
    var arrow = try #require(diagram.connectors.first)
    BadgePreset.changed.apply(to: &arrow)
    diagram = try diagram.applying([.changeShape(oval), .changeConnector(arrow)])
    let names = ["api", "oval", "api--oval", "note-1"]

    let controls = try SelectionBarControls(
      selection: Set(names.map(DropStage.identifier)),
      in: diagram,
    )

    #expect(controls?.items.first == .status(current: .changed, isShared: true))
  }

  @Test
  func `the bar offers exactly the actions in its table`() throws {
    let box = try #require(try Self.controls(["api"]))
    let arrow = try #require(try Self.controls(["api--oval"]))
    let note = try #require(try Self.controls(["note-1"]))
    let group = try #require(try Self.controls(["g"]))

    #expect(box.offers(.kind(.queue)))
    #expect(!box.offers(.kind(.group)))
    #expect(box.offers(.status(.new)))
    #expect(box.offers(.connect))
    #expect(arrow.offers(.addNote))
    #expect(!arrow.offers(.connect))
    #expect(!arrow.offers(.kind(.service)))
    #expect(note.offers(.delete))
    #expect(!note.offers(.status(nil)))
    #expect(!note.offers(.addNote))
    #expect(!group.offers(.kind(.rectangle)))
  }

  // MARK: Figures

  /// `SelectionStage.placed()` with the figure `fig` placed to its right.
  private static func withFigure() throws -> Diagram {
    try SelectionStage.placed().applying([
      .addFigure(MermaidSample.figure("fig", at: Point(x: 900, y: 0))),
    ])
  }

  @Test
  func `a selection of only figures gets no bar`() throws {
    let controls = try SelectionBarControls(
      selection: [DropStage.identifier("fig")],
      in: Self.withFigure(),
    )

    #expect(controls == nil)
  }

  @Test(arguments: [
    ("api", SelectionBarItem.status(current: .changed, isShared: true)),
    ("oval", .status(current: nil, isShared: true)),
    ("plain", .status(current: nil, isShared: true)),
    ("api--oval", .status(current: nil, isShared: true)),
  ])
  func `one shape or arrow with a figure is not a lone item: no Kind, Add a note or Connect`(
    name: String,
    status: SelectionBarItem,
  ) throws {
    let controls = try #require(try SelectionBarControls(
      selection: [DropStage.identifier(name), DropStage.identifier("fig")],
      in: Self.withFigure(),
    ))

    #expect(controls.items == [status, .divider, .action(.delete)])
    #expect(!controls.offers(.connect))
    #expect(!controls.offers(.addNote))
    #expect(!controls.offers(.kind(.rectangle)))
  }

  @Test
  func `a note with a figure gets Delete alone`() throws {
    let controls = try SelectionBarControls(
      selection: [DropStage.identifier("note-1"), DropStage.identifier("fig")],
      in: Self.withFigure(),
    )

    #expect(controls?.items == [.action(.delete)])
  }

  // MARK: Kinds

  @Test(arguments: [
    ShapePreset.person,
    .client,
    .service,
    .datastore,
    .queue,
    .external,
    .component,
  ])
  func `a kind box can become any of the eight kinds but Group, its own ticked`(
    kind: ShapePreset,
  ) throws {
    let shape = try SelectionStage.shape(kind, "box", title: "Box")

    let controls = try #require(try Self.controls(only: shape))

    #expect(controls.items.first == .kind(choices: Self.kinds, current: kind))
    #expect(Self.kinds == InsertItem.boxes.compactMap { item in
      if case let .box(preset) = item, preset != .group {
        return preset
      }
      return nil
    })
    #expect(SelectionBarControls.kindSymbol(for: kind) == InsertItem.box(kind).symbolName)
  }

  @Test(arguments: [ShapePreset.rectangle, .rounded, .ellipse, .diamond])
  func `a plain shape can become any of the four shapes, its own ticked`(
    shape preset: ShapePreset,
  ) throws {
    let shape = try SelectionStage.shape(preset, "shape", title: "")

    let controls = try #require(try Self.controls(only: shape))

    #expect(controls.items.first == .kind(choices: Self.shapes, current: preset))
    #expect(Self.shapes == InsertItem.shapes.compactMap { item in
      if case let .shape(preset) = item {
        return preset
      }
      return nil
    })
  }

  @Test
  func `a group, wrapping or not, has no Kind control`() throws {
    let group = try SelectionStage.shape(.group, "g", title: "Group")
    var bare = group
    bare.presetName = nil

    for shape in [group, bare] {
      let items = try #require(try Self.controls(only: shape)).items
      #expect(!items.contains { item in
        if case .kind = item {
          return true
        }
        return false
      })
    }
  }

  @Test
  func `a box with no kind shows a plain rectangle on its Kind button`() {
    #expect(SelectionBarControls.kindSymbol(for: nil) == SelectionBarControls
      .symbol(of: .rectangle))
  }

  @Test
  func `each kind's name is the Insert menu's, and each shape's too`() {
    #expect(Self.kinds.map(SelectionBarControls.title(of:)) == [
      "Person",
      "Client",
      "Service",
      "Datastore",
      "Queue",
      "External",
      "Component",
    ])
    #expect(Self.shapes.map(SelectionBarControls.title(of:)) == InsertItem.shapes.map(\.title))
  }

  @Test
  func `each kind's symbol is its box's, every shape has its own, and the system has them all`() {
    for kind in Self.kinds {
      #expect(SelectionBarControls.symbol(of: kind) == InsertItem.box(kind).symbolName)
    }
    let shapeSymbols = Self.shapes.map(SelectionBarControls.symbol(of:))
    #expect(Set(shapeSymbols).count == 4)
    for symbol in Self.kinds.map(SelectionBarControls.symbol(of:)) + shapeSymbols {
      #expect(NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil, "\(symbol)")
    }
  }

  @Test
  func `the Status menu is None, New, Changed and Removed`() {
    #expect(SelectionBarControls.statuses == [nil, .new, .changed, .removed])
    #expect(SelectionBarControls.statuses.map(SelectionBarControls.title(of:)) == [
      "None",
      "New",
      "Changed",
      "Removed",
    ])
  }

  @Test(arguments: [BadgePreset?.none, .new, .changed, .removed])
  func `one shape's own status is ticked, for a kind box, a plain shape and a group`(
    status: BadgePreset?,
  ) throws {
    for preset in [ShapePreset.service, .diamond, .group] {
      var shape = try SelectionStage.shape(preset, "box", title: "Box")
      status?.apply(to: &shape)

      let items = try #require(try Self.controls(only: shape)).items
      #expect(items.contains(.status(current: status, isShared: true)), "\(preset)")
    }
  }
}
