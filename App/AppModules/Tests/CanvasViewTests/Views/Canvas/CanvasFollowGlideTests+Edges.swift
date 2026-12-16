import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// The adjustment's glide at its edges: the half-point cutoff, the cap, the smallest zoom, the
/// zoom's number, and a glide of the person's own left alone.
extension CanvasFollowGlideTests {
  @Test(arguments: followings, [(grows: 0.8, glides: false), (grows: 1.2, glides: true)])
  func `a move under half a point is made at once, and one over it glides`(
    following: CanvasScrollView.Following,
    edge: (grows: Double, glides: Bool),
  ) throws {
    // The drawing is centred, so its middle moves by half of what it grows.
    let grows = Edge(
      name: "grows right by \(edge.grows)",
      before: [:],
      after: ["new": Point(x: 300 + edge.grows, y: 100)],
    )
    let stage = try Self.stage(grows, following: following)
    let plain = try Self.plain(grows, following: following)

    try Self.land(grows, on: stage)

    #expect(stage.view.isGliding == edge.glides)
    #expect(stage.arrival.isHolding != edge.glides)
    stage.glide.end()
    #expect(stage.view.visibleArea == plain.view.visibleArea)
    stage.close()
    plain.close()
  }

  @Test(arguments: followings)
  func `a change past the most in beats that adds something glides, then is redrawn`(
    following: CanvasScrollView.Following,
  ) throws {
    let many = Dictionary(uniqueKeysWithValues: (0 ..< 21).map { index in
      ("x\(index)", Point(x: Double(index % 7) * 120, y: 300 + Double(index / 7) * 60))
    })
    let edge = Edge(name: "21 removed, 1 added", before: many, after: ["new": Point(x: 500, y: 0)])
    let stage = try Self.stage(edge, following: following)
    let plain = try Self.plain(edge, following: following)

    try Self.land(edge, on: stage)

    #expect(stage.view.isGliding)
    #expect(stage.view.drawing.redraw.before != nil)
    #expect(stage.view.drawing.redraw.pictures == nil)
    stage.glide.end()
    #expect(Self.isSame(stage.view.visibleArea, plain.view.visibleArea))
    #expect(stage.arrival.isHolding)
    #expect(stage.view.drawing.redraw.pictures != nil)
    stage.close()
    plain.close()
  }

  @Test(arguments: followings)
  func `what leaves stays where it was on screen as the change lands, and moves with the view`(
    following: CanvasScrollView.Following,
  ) throws {
    let edge = Edge(name: "shrinks", before: ["d": Point(x: 0, y: 400)], after: [:])
    let stage = try Self.stage(edge, following: following)
    let before = stage.view.scene
    let box = try #require(before.shapes.first { $0.id.rawValue == "d" }).frame
    let shown = CanvasArea.viewRect(of: box, in: before)
    let was = stage.view.drawing.convert(shown, to: nil)
    let anchor = try Self.onScreen("a", in: stage.view)

    try Self.land(edge, on: stage)
    let landed = stage.view.drawing.leaving.convert(shown, to: nil)
    stage.glide.move(to: 0.5)
    let midway = stage.view.drawing.leaving.convert(shown, to: nil)
    let moved = try Self.onScreen("a", in: stage.view)

    #expect(Self.isSame(landed, was), "\(landed) was \(was)")
    #expect(midway != was)
    #expect(Self.isSame(
      midway.offsetBy(dx: anchor.minX - moved.minX, dy: anchor.minY - moved.minY),
      was,
    ))
    stage.close()
  }

  @Test(arguments: fitEdges)
  func `fitted, the zoom's number reads the new fit from the frame the change lands on`(
    edge: Edge,
  ) throws {
    let stage = try Self.stage(edge, following: .whole)
    let zoom = CanvasZoom()
    zoom.attach(to: stage.view)
    let plain = try Self.plain(edge, following: .whole)

    try Self.land(edge, on: stage)
    let landing = zoom.scale
    stage.glide.end()

    #expect(abs(landing - Double(plain.view.magnification)) < 0.000001)
    #expect(abs(zoom.scale - Double(plain.view.magnification)) < 0.000001)
    stage.close()
    plain.close()
  }

  @Test
  func `fitted at the smallest zoom, the view glides along at that zoom`() throws {
    let edge = Edge(
      name: "grows up at the smallest zoom",
      before: ["far": Point(x: 9000, y: 0)],
      after: ["far": Point(x: 9000, y: 0), "up": Point(x: 0, y: -500)],
    )
    let stage = try Self.stage(edge, following: .whole)
    let plain = try Self.plain(edge, following: .whole)
    let smallest = CanvasScrollView.zoomRange.lowerBound
    try #require(stage.view.magnification == smallest)
    let before = try Self.onScreen("a", in: stage.view)

    try Self.land(edge, on: stage)
    #expect(try Self.isSame(Self.onScreen("a", in: stage.view), before))
    #expect(stage.view.isGliding)
    stage.glide.move(to: 0.5)
    #expect(stage.view.magnification == smallest)
    stage.glide.end()

    #expect(stage.view.magnification == smallest)
    #expect(Self.isSame(stage.view.visibleArea, plain.view.visibleArea))
    #expect(stage.view.following == .whole)
    stage.close()
    plain.close()
  }

  @Test
  func `a person's own scene while a change plays leaves a Zoom to Fit glide running`() throws {
    let edge = Edge(name: "grows down", before: [:], after: ["new": Point(x: 0, y: 400)])
    let stage = try Self.stage(edge, following: .person)
    try Self.land(edge, on: stage)
    try #require(stage.arrival.isHolding)
    stage.view.showWhole()
    try #require(stage.view.isGliding)

    stage.view.scene = try stage.view.scene.selecting([ItemIdentifier(validating: "a")])

    #expect(stage.view.isGliding)
    stage.close()
  }

  @Test(arguments: followings)
  func `a change with nothing to play is placed at once, as a plain landing is`(
    following: CanvasScrollView.Following,
  ) throws {
    let stage = try Self.stage(Edge(name: "", before: [:], after: [:]), following: following)
    let diagram = try Stage.diagram()
    let plain = try Self.plain(Edge(name: "", before: [:], after: [:]), following: following)

    // Only the title changes: the difference is not empty, but nothing drawn moves.
    try stage.view.land(from: diagram, to: diagram.applying([.setTitle("Renamed")]), number: 1)

    #expect(!stage.view.isGliding)
    #expect(stage.view.arrival == nil)
    #expect(stage.view.motions.isEmpty)
    #expect(stage.view.visibleArea == plain.view.visibleArea)
    stage.close()
    plain.close()
  }
}
