import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A change from outside that moves where the following rule puts the drawing, in a view the
/// person has not placed: the change lands on the picture as it was, the view glides to the
/// rule's new place or fit, with the motion held at its start, then the motion plays. Both are
/// played here by hand, with no clock.
@MainActor
struct CanvasFollowGlideTests {
  typealias Stage = ArrivalStage

  /// A change by what it does: the boxes it starts from and the boxes it ends with, each with
  /// `a`, `b` and `c`.
  struct Edge: CustomTestStringConvertible, Sendable {
    let name: String
    let before: [String: Point]
    let after: [String: Point]

    var testDescription: String {
      name
    }
  }

  /// Changes that move the drawing's bounds while it stays smaller than the window, so it is
  /// centred before and after, and a fit stays at actual size, the zoom's limit.
  nonisolated static let edges = [
    Edge(name: "grows down", before: [:], after: ["new": Point(x: 0, y: 400)]),
    Edge(name: "grows right", before: [:], after: ["new": Point(x: 500, y: 0)]),
    Edge(name: "grows up and left", before: [:], after: ["new": Point(x: -150, y: -120)]),
    Edge(name: "shrinks", before: ["d": Point(x: 0, y: 400)], after: [:]),
  ]

  /// Changes that move the zoom Zoom to Fit shows the drawing at.
  nonisolated static let fitEdges = [
    Edge(name: "the fit zooms out", before: [:], after: ["far": Point(x: 1500, y: 0)]),
    Edge(name: "the fit zooms in", before: ["far": Point(x: 1500, y: 0)], after: [:]),
  ]

  nonisolated static let followings: [CanvasScrollView.Following] = [.opening, .whole]

  /// A stage showing the edge's first boxes, following as asked.
  static func stage(
    _ edge: Edge,
    following: CanvasScrollView.Following,
    lessMotion: Bool = false,
    seesWindow: Bool = true,
  ) throws -> Stage {
    let stage = try Stage(
      Stage.diagram(adding: edge.before),
      lessMotion: lessMotion,
      seesWindow: seesWindow,
    )
    if following == .whole {
      stage.view.showWhole()
      stage.glide.end()
    }
    if following == .person {
      stage.view.following = .person
    }
    return stage
  }

  /// Hands the stage the edge's change from outside.
  static func land(
    _ edge: Edge,
    on stage: Stage,
    number: Int = 1,
  ) throws {
    try stage.view.land(
      from: Stage.diagram(adding: edge.before),
      to: Stage.diagram(adding: edge.after),
      number: number,
    )
  }

  /// A stage that was handed the edge's second boxes as a scene of the person's own, placed at
  /// once as the rule asks.
  static func plain(
    _ edge: Edge,
    following: CanvasScrollView.Following,
  ) throws -> Stage {
    let plain = try stage(edge, following: following, lessMotion: true)
    plain.view.scene = try DiagramScene(
      diagram: Stage.diagram(adding: edge.after),
      measurer: CoreTextMeasurer(),
    )
    return plain
  }

  /// Where the named box is in the window, in the window's points.
  static func onScreen(
    _ name: String,
    in view: CanvasScrollView,
  ) throws -> CGRect {
    let scene = view.scene
    let box = try #require(scene.shapes.first { $0.id.rawValue == name })
    return view.drawing.convert(CanvasArea.viewRect(of: box.frame, in: scene), to: nil)
  }

  /// Whether two rectangles on screen are the same to a thousandth of a point, far within a
  /// pixel: zooms that are not whole numbers leave sums a few billionths apart.
  static func isSame(
    _ one: CGRect,
    _ other: CGRect,
  ) -> Bool {
    abs(one.minX - other.minX) < 0.001 && abs(one.minY - other.minY) < 0.001
      && abs(one.width - other.width) < 0.001 && abs(one.height - other.height) < 0.001
  }

  /// Whether two areas of the scene are the same to a thousandth of a unit.
  static func isSame(
    _ one: Rect,
    _ other: Rect,
  ) -> Bool {
    isSame(
      CGRect(x: one.minX, y: one.minY, width: one.size.width, height: one.size.height),
      CGRect(x: other.minX, y: other.minY, width: other.size.width, height: other.size.height),
    )
  }

  @Test(arguments: followings, edges + fitEdges)
  func `as opened or fitted, the frame a change lands on is the picture before it`(
    following: CanvasScrollView.Following,
    edge: Edge,
  ) throws {
    let stage = try Self.stage(edge, following: following)
    let before = try Self.onScreen("a", in: stage.view)
    let zoom = stage.view.magnification

    try Self.land(edge, on: stage)

    let after = try Self.onScreen("a", in: stage.view)
    #expect(Self.isSame(after, before), "\(edge.name): \(after) was \(before)")
    #expect(stage.view.magnification == zoom)
    #expect(stage.view.isGliding, "\(edge.name)")
    #expect(!stage.arrival.isHolding)
    stage.close()
  }

  @Test(arguments: followings, edges)
  func `as opened or fitted, the view glides to the rule's new place, then the motion plays`(
    following: CanvasScrollView.Following,
    edge: Edge,
  ) throws {
    let stage = try Self.stage(edge, following: following)
    let plain = try Self.plain(edge, following: following)
    try Self.land(edge, on: stage)
    try #require(stage.view.isGliding)

    stage.glide.end()

    #expect(stage.view.visibleArea == plain.view.visibleArea, "\(edge.name)")
    #expect(stage.view.magnification == plain.view.magnification)
    #expect(stage.view.following == following)
    #expect(stage.arrival.isHolding)
    stage.arrival.end()
    #expect(stage.looks.isEmpty)
    #expect(stage.view.visibleArea == plain.view.visibleArea, "\(edge.name)")
    stage.close()
    plain.close()
  }

  @Test(arguments: fitEdges)
  func `fitted, a change to the fit's zoom glides the zoom there, then stays fitted`(
    edge: Edge,
  ) throws {
    let stage = try Self.stage(edge, following: .whole)
    let plain = try Self.plain(edge, following: .whole)
    let from = stage.view.magnification
    try Self.land(edge, on: stage)
    try #require(stage.view.isGliding)
    let to = plain.view.magnification
    try #require(abs(to - from) > 0.01)

    stage.glide.move(to: 0.5)
    let between = stage.view.magnification
    stage.glide.end()

    #expect(between > min(from, to) && between < max(from, to), "\(between)")
    #expect(stage.view.magnification == to)
    #expect(Self.isSame(stage.view.visibleArea, plain.view.visibleArea))
    #expect(stage.view.following == .whole)
    #expect(stage.arrival.isHolding)
    stage.close()
    plain.close()
  }

  @Test(arguments: followings)
  func `through the glide the motion is held at its start, what leaves whole`(
    following: CanvasScrollView.Following,
  ) throws {
    let edge = Edge(
      name: "one box leaves and one arrives",
      before: ["d": Point(x: 0, y: 400)],
      after: ["new": Point(x: 500, y: 0)],
    )
    let stage = try Self.stage(edge, following: following)
    try Self.land(edge, on: stage)
    try #require(stage.view.isGliding)

    stage.glide.move(to: 0.5)

    #expect(try stage.look(of: "new")?.opacity == 0)
    let look = try stage.leavingLook(of: "d")
    let leaving = try #require(look)
    #expect(leaving.opacity == 1 && leaving.scale == 1)
    #expect(!stage.arrival.isHolding)
    stage.close()
  }

  @Test(arguments: followings)
  func `a second change landing during the glide waits, then plays the same way`(
    following: CanvasScrollView.Following,
  ) throws {
    let first = Edge(name: "first", before: [:], after: ["new": Point(x: 0, y: 400)])
    let second = Edge(
      name: "second",
      before: first.after,
      after: ["new": Point(x: 0, y: 400), "more": Point(x: 500, y: 0)],
    )
    let stage = try Self.stage(first, following: following)
    let plain = try Self.plain(second, following: following)
    try Self.land(first, on: stage)
    try #require(stage.view.isGliding)

    try Self.land(second, on: stage, number: 2)

    #expect(!stage.draws("more"))
    stage.glide.end()
    let before = try Self.onScreen("a", in: stage.view)
    stage.arrival.end()
    #expect(stage.draws("more"))
    #expect(try Self.isSame(Self.onScreen("a", in: stage.view), before))
    #expect(stage.view.isGliding)
    stage.glide.end()
    #expect(stage.view.visibleArea == plain.view.visibleArea)
    #expect(stage.arrival.isHolding)
    stage.close()
    plain.close()
  }

  @Test(arguments: followings, [true, false])
  func `the person's own scene during the glide shows at once, placed as the rule asks`(
    following: CanvasScrollView.Following,
    sameSize: Bool,
  ) throws {
    let edge = Edge(name: "grows down", before: [:], after: ["new": Point(x: 0, y: 400)])
    let own = sameSize ? edge : Edge(name: "own", before: [:], after: ["own": Point(x: 500, y: 0)])
    let stage = try Self.stage(edge, following: following)
    let plain = try Self.plain(own, following: following)
    try Self.land(edge, on: stage)
    try #require(stage.view.isGliding)

    // A click on a box: the same drawing, selected.
    stage.view.scene = try plain.view.scene.selecting([ItemIdentifier(validating: "a")])

    #expect(!stage.view.isGliding)
    #expect(stage.looks.isEmpty)
    #expect(stage.view.visibleArea == plain.view.visibleArea)
    #expect(stage.view.following == following)
    stage.close()
    plain.close()
  }

  @Test(arguments: followings)
  func `in a window nobody sees, the view is placed at once`(
    following: CanvasScrollView.Following,
  ) throws {
    let edge = Edge(name: "grows down", before: [:], after: ["new": Point(x: 0, y: 400)])
    let stage = try Self.stage(edge, following: following, seesWindow: false)
    let plain = try Self.plain(edge, following: following)

    try Self.land(edge, on: stage)

    #expect(!stage.view.isGliding)
    #expect(stage.view.visibleArea == plain.view.visibleArea)
    #expect(stage.looks.isEmpty)
    stage.close()
    plain.close()
  }

  @Test(arguments: followings)
  func `a pinch during the glide ends it where it is and the motion plays`(
    following: CanvasScrollView.Following,
  ) throws {
    let edge = Edge(name: "grows down", before: [:], after: ["new": Point(x: 0, y: 400)])
    let stage = try Self.stage(edge, following: following)
    try Self.land(edge, on: stage)
    try #require(stage.view.isGliding)
    stage.glide.move(to: 0.5)
    let shown = stage.view.contentView.bounds.origin

    NotificationCenter.default.post(
      name: NSScrollView.willStartLiveMagnifyNotification,
      object: stage.view,
    )

    #expect(!stage.view.isGliding)
    #expect(stage.view.contentView.bounds.origin == shown)
    #expect(stage.view.following == .person)
    #expect(stage.arrival.isHolding)
    stage.close()
  }

  @Test(arguments: followings)
  func `a change past the most in beats glides like any other, then is redrawn`(
    following: CanvasScrollView.Following,
  ) throws {
    let many = Dictionary(uniqueKeysWithValues: (0 ..< 21).map { index in
      ("x\(index)", Point(x: Double(index % 7) * 120, y: 300 + Double(index / 7) * 60))
    })
    let edge = Edge(name: "21 removed", before: many, after: [:])
    let stage = try Self.stage(edge, following: following)
    let plain = try Self.plain(edge, following: following)

    try Self.land(edge, on: stage)

    #expect(stage.view.isGliding)
    #expect(!stage.arrival.isHolding)
    stage.glide.end()
    #expect(Self.isSame(stage.view.visibleArea, plain.view.visibleArea))
    #expect(stage.arrival.isHolding)
    stage.arrival.end()
    #expect(!stage.arrival.isHolding)
    #expect(stage.looks.isEmpty)
    #expect(Self.isSame(stage.view.visibleArea, plain.view.visibleArea))
    stage.close()
    plain.close()
  }

  @Test(arguments: followings)
  func `from an empty drawing, the first boxes glide in, then arrive`(
    following: CanvasScrollView.Following,
  ) throws {
    let empty = try DragStage.boxes([:])
    let stage = try Stage(empty)
    if following == .whole {
      stage.view.showWhole()
      stage.glide.end()
    }
    let plain = try Self.plain(Edge(name: "boxes", before: [:], after: [:]), following: following)

    try stage.view.land(from: empty, to: Stage.diagram(), number: 1)
    let glided = stage.view.isGliding
    stage.glide.end()

    #expect(glided)
    #expect(stage.view.visibleArea == plain.view.visibleArea)
    #expect(stage.arrival.isHolding)
    stage.close()
    plain.close()
  }
}
