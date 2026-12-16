import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// An arrow a change from outside added draws itself on the canvas: held undrawn while the view
/// glides, then drawn from its start to its end over 0.3 s, easing in and out. The person's own
/// scene, and Reduce Motion, show it whole at once. Played here by hand, with no clock.
@MainActor
struct CanvasArrowDrawingTests {
  private typealias Stage = ArrivalStage

  private static func arrow(
    from start: String,
    to end: String,
  ) throws -> DiagramEdit {
    try .addConnector(DiagramConnector(
      id: ItemIdentifier(validating: "\(start)--\(end)"),
      from: ItemIdentifier(validating: start),
      to: ItemIdentifier(validating: end),
      label: "",
      subtitle: "",
      line: DiagramStroke(color: nil, width: 1, pattern: .solid),
      startHead: nil,
      endHead: .filled,
      badge: nil,
      isCrossedOut: false,
      presetName: nil,
    ))
  }

  /// The boxes with more added at the places given, and an arrow from `a` to each named.
  private static func diagram(
    adding added: [String: Point] = [:],
    arrowsTo targets: [String],
  ) throws -> Diagram {
    try Stage.diagram(adding: added).applying(targets.map { name in
      try arrow(from: "a", to: name)
    })
  }

  private static func drawn(
    _ name: String,
    on stage: Stage,
  ) throws -> Double? {
    try stage.look(of: name)?.drawn
  }

  @Test
  func `an arrow added between boxes on screen is held undrawn, then draws itself`() throws {
    let stage = try Stage()

    try stage.view.land(from: Stage.diagram(), to: Self.diagram(arrowsTo: ["b"]), number: 1)

    #expect(stage.arrival.isHolding)
    #expect(try Self.drawn("a--b", on: stage) == 0)
    #expect(try stage.look(of: "a--b")?.opacity == 0)
    stage.arrival.move(to: 0.15)
    #expect(try stage.look(of: "a--b")?.opacity == 1)
    #expect(try abs((Self.drawn("a--b", on: stage) ?? 0) - 0.5) < 0.001)
    stage.arrival.end()
    #expect(stage.looks.isEmpty)
    stage.close()
  }

  @Test
  func `an arrow to a box out of view stays undrawn through the glide`() throws {
    let stage = try Stage()
    stage.view.following = .person

    try stage.view.land(
      from: Stage.diagram(),
      to: Self.diagram(adding: ["far": Point(x: 1500, y: 0)], arrowsTo: ["far"]),
      number: 1,
    )
    try #require(stage.view.isGliding)
    stage.glide.move(to: 0.5)

    #expect(try Self.drawn("a--far", on: stage) == 0)
    stage.glide.end()
    #expect(stage.arrival.isHolding)
    #expect(try Self.drawn("a--far", on: stage) == 0)
    stage.arrival.move(to: 0.3)
    #expect(try abs((Self.drawn("a--far", on: stage) ?? 0) - 0.5) < 0.001)
    stage.close()
  }

  @Test
  func `with less motion asked for, an added arrow fades in drawn whole`() throws {
    let stage = try Stage(lessMotion: true)

    try stage.view.land(from: Stage.diagram(), to: Self.diagram(arrowsTo: ["b"]), number: 1)
    stage.arrival.move(to: 0.15)

    #expect(stage.arrival.isHolding)
    #expect(try stage.look(of: "a--b") == ItemLook(opacity: 0.5, scale: 1))
    #expect(stage.draws("a--b"))
    stage.close()
  }

  @Test
  func `the person's own scene mid-draw, as an undo brings, shows everything whole at once`(
  ) throws {
    let stage = try Stage()
    let after = try Self.diagram(arrowsTo: ["b", "c"])
    try stage.view.land(from: Stage.diagram(), to: after, number: 1)
    stage.arrival.move(to: 0.15)
    try stage.view.land(
      from: after,
      to: Self.diagram(adding: ["late": Point(x: 500, y: 300)], arrowsTo: ["b", "c"]),
      number: 2,
    )
    let own = try DiagramScene(diagram: after, measurer: CoreTextMeasurer())
      .selecting([ItemIdentifier(validating: "a")])

    stage.view.scene = own

    #expect(stage.view.scene == own)
    #expect(stage.draws("a--b"))
    #expect(stage.draws("a--c"))
    #expect(stage.looks.isEmpty)
    #expect(stage.leavingLooks.isEmpty)
    #expect(stage.view.motions.isEmpty)
    #expect(stage.view.arrival == nil)
    stage.arrival.end()
    #expect(stage.view.scene == own)
    #expect(stage.looks.isEmpty)
    #expect(!stage.arrival.isHolding)
    stage.close()
  }

  @Test
  func `an arrow added while a box arrives waits, then draws from what is drawn`() throws {
    let stage = try Stage()
    let first = try Stage.diagram(adding: ["new": Point(x: 500, y: 100)])
    let second = try Self.diagram(adding: ["new": Point(x: 500, y: 100)], arrowsTo: ["b"])
    try stage.view.land(from: Stage.diagram(), to: first, number: 1)
    stage.glide.end()
    stage.arrival.move(to: 0.125)

    stage.view.land(from: first, to: second, number: 2)

    #expect(try stage.look(of: "a--b") == nil)
    #expect(!stage.draws("a--b"))
    stage.arrival.end()
    #expect(stage.draws("a--b"))
    #expect(try Self.drawn("a--b", on: stage) == 0)
    #expect(try stage.look(of: "new") == nil)
    stage.arrival.move(to: 0.15)
    #expect(try abs((Self.drawn("a--b", on: stage) ?? 0) - 0.5) < 0.001)
    stage.close()
  }
}
