import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A change from outside reaches the canvas with its scene, in one update, while the canvas still
/// draws the scene before. One that lands while another plays waits for it to end; newer ones
/// fold into the one waiting. A scene of the person's own shows at once and drops what waits.
@MainActor
struct CanvasOutsideChangeTests {
  private typealias Stage = ArrivalStage

  private static func isClose(
    _ look: ItemLook?,
    _ opacity: Double,
    _ scale: Double,
  ) -> Bool {
    guard let look else {
      return false
    }

    return abs(look.opacity - opacity) < 0.001 && abs(look.scale - scale) < 0.001
  }

  /// Boxes in view, by name.
  private static func inView(_ names: [String]) -> [String: Point] {
    var places: [String: Point] = [:]
    for (index, name) in names.enumerated() {
      places[name] = Point(x: 450 + Double(index % 3) * 60, y: 50 + Double(index / 3) * 60)
    }
    return places
  }

  /// Changes from outside that add, remove and alter nothing drawn, by what they do.
  nonisolated static let quiet: [(String, @Sendable (Diagram) throws -> Diagram)] = [
    ("nothing at all", { diagram in
      diagram
    }),
    ("a new title", { diagram in
      try diagram.applying([.setTitle("Saved elsewhere")])
    }),
  ]

  @Test(arguments: [0, 1, 5])
  func `the items a change adds arrive together, and with none added nothing plays`(
    count: Int,
  ) throws {
    let stage = try Stage()
    let names = (0 ..< count).map { index in
      "new\(index)"
    }
    let after = try Stage.diagram(adding: Self.inView(names))

    let scene = try stage.view.land(from: Stage.diagram(), to: after, number: 1)
    #expect(stage.view.isGliding == (count > 0))
    stage.glide.end()

    #expect(stage.view.scene == scene)
    #expect(Set(stage.looks.keys.map(\.rawValue)) == Set(names))
    for name in names {
      #expect(try Self.isClose(stage.look(of: name), 0, 0.92), "\(name)")
    }
    #expect(stage.arrival.isHolding == (count > 0))
    #expect(!stage.view.isGliding)
    stage.close()
  }

  @Test(arguments: quiet)
  func `a change that adds nothing shows its scene at once, with no motion`(
    name _: String,
    change: @Sendable (Diagram) throws -> Diagram,
  ) throws {
    let stage = try Stage()
    let before = try Stage.diagram()

    let scene = try stage.view.land(from: before, to: change(before), number: 1)

    #expect(stage.view.scene == scene)
    #expect(stage.looks.isEmpty)
    #expect(!stage.arrival.isHolding)
    #expect(!stage.view.isGliding)
    stage.close()
  }

  @Test(arguments: quiet)
  func `a change that adds nothing waits while one plays, then shows at once`(
    name _: String,
    change: @Sendable (Diagram) throws -> Diagram,
  ) throws {
    let stage = try Stage()
    let first = try Stage.diagram(adding: ["new": Point(x: 500, y: 100)])
    let firstScene = try stage.view.land(from: Stage.diagram(), to: first, number: 1)
    stage.glide.end()
    stage.arrival.move(to: 0.125)

    let second = try stage.view.land(from: first, to: change(first), number: 2)

    #expect(stage.view.scene == firstScene)
    #expect(try Self.isClose(stage.look(of: "new"), 0.68464, 0.97477))
    stage.arrival.end()
    #expect(stage.view.scene == second)
    #expect(stage.looks.isEmpty)
    #expect(!stage.arrival.isHolding)
    stage.close()
  }

  @Test
  func `three changes in one motion: the first plays out, then one motion to the newest`(
  ) throws {
    let stage = try Stage()
    let one = try Stage.diagram(adding: ["one": Point(x: 450, y: 50)])
    let two = try Stage.diagram(adding: [
      "one": Point(x: 450, y: 50),
      "two": Point(x: 450, y: 150),
    ])
    let three = try Stage.diagram(adding: [
      "one": Point(x: 450, y: 50),
      "two": Point(x: 450, y: 150),
      "three": Point(x: 450, y: 250),
    ])
    try stage.view.land(from: Stage.diagram(), to: one, number: 1)
    stage.glide.end()
    stage.arrival.move(to: 0.125)

    stage.view.land(from: one, to: two, number: 2)
    let newest = stage.view.land(from: two, to: three, number: 3)

    #expect(try Self.isClose(stage.look(of: "one"), 0.68464, 0.97477))
    #expect(!stage.draws("two"))
    #expect(!stage.draws("three"))
    stage.arrival.end()
    #expect(stage.view.scene == newest)
    #expect(try stage.look(of: "one") == nil)
    #expect(try Self.isClose(stage.look(of: "two"), 0, 0.92))
    #expect(try Self.isClose(stage.look(of: "three"), 0, 0.92))
    stage.glide.end()
    stage.arrival.move(to: 0.125)
    #expect(try Self.isClose(stage.look(of: "two"), 0.68464, 0.97477))
    #expect(try Self.isClose(stage.look(of: "three"), 0.68464, 0.97477))
    stage.arrival.end()
    #expect(stage.looks.isEmpty)
    #expect(!stage.arrival.isHolding)
    stage.close()
  }

  @Test
  func `a waiting change that removes an item still arriving lets it leave from full`() throws {
    let stage = try Stage()
    let base = try Stage.diagram()
    let added = try Stage.diagram(adding: ["new": Point(x: 500, y: 100)])
    stage.view.land(from: base, to: added, number: 1)
    stage.glide.end()
    stage.arrival.move(to: 0.125)

    let back = stage.view.land(from: added, to: base, number: 2)
    stage.arrival.end()
    stage.glide.end()

    #expect(stage.view.scene == back)
    #expect(!stage.draws("new"))
    #expect(stage.looks.isEmpty)
    #expect(try stage.leavingLook(of: "new") == ItemLook(opacity: 1, scale: 1))
    #expect(stage.arrival.isHolding)
    stage.arrival.end()
    #expect(stage.leavingLooks.isEmpty)
    #expect(!stage.arrival.isHolding)
    stage.close()
  }

  @Test
  func `a second change the same as the first, under a new number, waits and arrives again`(
  ) throws {
    let stage = try Stage()
    let base = try Stage.diagram()
    let added = try Stage.diagram(adding: ["new": Point(x: 500, y: 100)])
    stage.view.land(from: base, to: added, number: 1)
    stage.glide.end()
    stage.arrival.move(to: 0.125)

    stage.view.land(from: base, to: added, number: 2)

    #expect(try Self.isClose(stage.look(of: "new"), 0.68464, 0.97477))
    stage.arrival.end()
    #expect(try Self.isClose(stage.look(of: "new"), 0, 0.92))
    #expect(stage.arrival.isHolding)
    stage.close()
  }

  @Test
  func `the same change handed again with its scene, as a later redraw, changes nothing`(
  ) throws {
    let stage = try Stage()
    let first = try Stage.diagram(adding: ["new": Point(x: 500, y: 100)])
    let second = try Stage.diagram(adding: [
      "new": Point(x: 500, y: 100),
      "more": Point(x: 500, y: 300),
    ])
    let change = try OutsideChange(number: 1, from: Stage.diagram(), to: first)
    let scene = DiagramScene(diagram: first, measurer: CoreTextMeasurer())
    stage.view.show(scene, change: change)
    stage.glide.end()
    stage.arrival.move(to: 0.125)
    let waiting = OutsideChange(number: 2, from: first, to: second)
    let waitingScene = DiagramScene(diagram: second, measurer: CoreTextMeasurer())
    stage.view.show(waitingScene, change: waiting)

    stage.view.show(waitingScene, change: waiting)

    #expect(try Self.isClose(stage.look(of: "new"), 0.68464, 0.97477))
    #expect(!stage.draws("more"))
    stage.arrival.end()
    #expect(try Self.isClose(stage.look(of: "more"), 0, 0.92))
    stage.close()
  }

  @Test
  func `a scene of the person's own while a change waits shows at once and drops the wait`(
  ) throws {
    let stage = try Stage()
    let first = try Stage.diagram(adding: ["new": Point(x: 500, y: 100)])
    let second = try Stage.diagram(adding: [
      "new": Point(x: 500, y: 100),
      "more": Point(x: 500, y: 300),
    ])
    try stage.view.land(from: Stage.diagram(), to: first, number: 1)
    stage.arrival.move(to: 0.125)
    let waiting = OutsideChange(number: 2, from: first, to: second)
    stage.view.show(DiagramScene(diagram: second, measurer: CoreTextMeasurer()), change: waiting)
    let own = try DiagramScene(
      diagram: second.applying([.setTitle("Clicked")]),
      measurer: CoreTextMeasurer(),
    ).selecting([ItemIdentifier(validating: "a")])

    stage.view.show(own, change: waiting)

    #expect(stage.view.scene == own)
    #expect(stage.looks.isEmpty)
    stage.arrival.end()
    #expect(stage.view.scene == own)
    #expect(stage.looks.isEmpty)
    #expect(!stage.arrival.isHolding)
    stage.close()
  }

  @Test
  func `with less motion, changes landing together play in turn and none glides`(
  ) throws {
    let stage = try Stage(lessMotion: true)
    let first = try Stage.diagram(adding: ["new": Point(x: 500, y: 100)])
    let second = try Stage.diagram(adding: [
      "new": Point(x: 500, y: 100),
      "more": Point(x: 500, y: 300),
    ])

    try stage.view.land(from: Stage.diagram(), to: first, number: 1)
    let scene = stage.view.land(from: first, to: second, number: 2)
    let waiting = stage.view.scene
    stage.arrival.end()

    #expect(waiting != scene)
    #expect(stage.view.scene == scene)
    #expect(try stage.look(of: "more") == ItemLook(opacity: 0, scale: 1))
    #expect(stage.arrival.isHolding)
    #expect(!stage.view.isGliding)
    stage.close()
  }

  @Test
  func `an added figure arrives as a box does, growing as it fades in`() throws {
    let stage = try Stage()
    let figure = try DiagramFigure(
      id: ItemIdentifier(validating: "fig"),
      title: "",
      notation: FigureNotation(validating: "mermaid"),
      source: "graph TD; a --> b",
      position: DiagramPosition(point: Point(x: 450, y: 100), isPlacedByPerson: true),
      size: Size(width: 200, height: 120),
    )
    let base = try Stage.diagram()

    try stage.view.land(from: base, to: base.applying([.addFigure(figure)]), number: 1)
    stage.glide.end()
    stage.arrival.move(to: 0.125)

    #expect(try Self.isClose(stage.look(of: "fig"), 0.68464, 0.97477))
    stage.close()
  }

  @Test
  func `a late end of an arrival the person cut short does not show items held for a glide`(
  ) throws {
    let stage = try Stage()
    stage.view.following = .person
    let near = try Stage.diagram(adding: ["new": Point(x: 300, y: 300)])
    let far = try Stage.diagram(adding: [
      "new": Point(x: 300, y: 300),
      "far": Point(x: 1500, y: 0),
    ])
    try stage.view.land(from: Stage.diagram(), to: near, number: 1)
    stage.arrival.move(to: 0.125)
    stage.view.scene = try DiagramScene(diagram: near, measurer: CoreTextMeasurer())
      .selecting([ItemIdentifier(validating: "a")])
    stage.view.land(from: near, to: far, number: 2)
    try #require(stage.view.isGliding)
    try #require(stage.look(of: "far")?.opacity == 0)

    stage.arrival.end()

    #expect(try stage.look(of: "far")?.opacity == 0)
    #expect(stage.view.isGliding)
    stage.glide.end()
    #expect(stage.arrival.isHolding)
    #expect(try stage.look(of: "far")?.opacity == 0)
    stage.arrival.end()
    #expect(stage.looks.isEmpty)
    stage.close()
  }
}
