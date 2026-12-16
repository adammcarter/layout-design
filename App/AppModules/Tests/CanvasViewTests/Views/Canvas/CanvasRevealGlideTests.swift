import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A change from outside that added items the window cannot see, handed to the canvas with the
/// scene that holds them: the canvas decides on that scene, once it has placed it; it glides,
/// played here by hand with no clock.
@MainActor
struct CanvasRevealGlideTests {
  /// A canvas over boxes in an 800 by 600 window that is never shown, the zoom that reads it,
  /// and the hands that play its glides and its arrivals.
  @MainActor
  private struct Stage {
    static let size = CGSize(width: 800, height: 600)

    let view: CanvasScrollView
    let zoom: CanvasZoom
    let window: NSWindow
    let hand: GlideHand
    let arrival: GlideHand

    init(
      _ places: [String: Point],
      lessMotion: Bool = false,
    ) throws {
      let scene = try CanvasRevealGlideTests.scene(places)
      let view = CanvasScrollView(scene: scene, drawing: AtOnceDrawingView(scene: scene))
      view.isWindowSeen = { _ in
        true
      }
      view.automaticallyAdjustsContentInsets = false
      view.contentInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
      view.prefersLessMotion = {
        lessMotion
      }
      let window = NSWindow(
        contentRect: NSRect(origin: .zero, size: Self.size),
        styleMask: [.borderless],
        backing: .buffered,
        defer: true,
      )
      window.isReleasedWhenClosed = false
      window.contentView = view
      let zoom = CanvasZoom()
      zoom.attach(to: view)
      let hand = GlideHand()
      view.glidePlayer = { moveTo, end in
        hand.take(moveTo: moveTo, end: end)
      }
      let arrival = GlideHand()
      view.arrivalPlayer = { moveTo, end in
        arrival.take(moveTo: moveTo, end: end)
      }
      window.setContentSize(Self.size)
      view.setFrameSize(Self.size)
      view.layoutSubtreeIfNeeded()
      self.view = view
      self.zoom = zoom
      self.window = window
      self.hand = hand
      self.arrival = arrival
    }

    func close() {
      window.close()
    }
  }

  static let boxes: [String: Point] = [
    "a": Point(x: 0, y: 0),
    "b": Point(x: 300, y: 0),
    "c": Point(x: 0, y: 200),
  ]

  private static func scene(_ places: [String: Point]) throws -> DiagramScene {
    try DiagramScene(diagram: DragStage.boxes(places), measurer: CoreTextMeasurer())
  }

  /// The boxes with more added at the places given.
  private static func diagram(adding added: [String: Point] = [:]) throws -> Diagram {
    try DragStage.boxes(boxes.merging(added) { first, _ in
      first
    })
  }

  /// The scene of the boxes with more added at the places given.
  private static func scene(adding added: [String: Point]) throws -> DiagramScene {
    try DiagramScene(diagram: diagram(adding: added), measurer: CoreTextMeasurer())
  }

  /// Hands the stage's canvas the boxes with more added at the places given, with the change
  /// from outside that added them. The scene handed over.
  @discardableResult
  private static func land(
    adding added: [String: Point],
    on stage: Stage,
  ) throws -> DiagramScene {
    try stage.view.land(from: diagram(), to: diagram(adding: added), number: 1)
  }

  private static func frame(
    of name: String,
    in scene: DiagramScene,
  ) throws -> Rect {
    let identifier = try ItemIdentifier(validating: name)
    return try #require(scene.shapes.first { $0.id == identifier }).frame
  }

  /// Whether the outer rectangle holds the inner one, to within a point.
  private static func holds(
    _ outer: Rect,
    _ inner: Rect,
  ) -> Bool {
    inner.minX >= outer.minX - 1 && inner.maxX <= outer.maxX + 1
      && inner.minY >= outer.minY - 1 && inner.maxY <= outer.maxY + 1
  }

  @Test
  func `a change handed with its scene glides the new box into view, with the margin`(
  ) throws {
    let stage = try Stage(Self.boxes)
    stage.view.following = .person

    let added = try Self.land(adding: ["new": Point(x: 1500, y: 0)], on: stage)
    #expect(stage.view.isGliding)
    stage.hand.end()

    let shown = stage.view.visibleArea
    let box = try Self.frame(of: "new", in: added)
    #expect(Self.holds(shown, box.insetBy(horizontal: -40, vertical: -40)), "\(shown)")
    #expect(abs(stage.view.magnification - 1) < 0.001)
    #expect(stage.view.following == .person)
    stage.close()
  }

  @Test
  func `a reveal at the same zoom moves the view straight along at that zoom`() throws {
    let stage = try Stage(Self.boxes)
    stage.view.following = .person
    let start = stage.view.contentView.bounds.origin

    try Self.land(adding: ["new": Point(x: 1500, y: 0)], on: stage)
    var seen: [CGFloat: (origin: CGPoint, zoom: CGFloat)] = [:]
    for progress in [0.25, 0.5, 0.75] as [CGFloat] {
      stage.hand.move(to: progress)
      seen[progress] = (stage.view.contentView.bounds.origin, stage.view.magnification)
    }
    stage.hand.end()

    let end = stage.view.contentView.bounds.origin
    #expect(end.x > start.x + 100)
    #expect(seen.count == 3)
    for (progress, (origin, zoom)) in seen {
      #expect(abs(zoom - 1) < 0.001)
      #expect(abs(origin.x - (start.x + (end.x - start.x) * progress)) < 1, "\(origin)")
      #expect(abs(origin.y - (start.y + (end.y - start.y) * progress)) < 1, "\(origin)")
    }
    stage.close()
  }

  @Test
  func `with less motion asked for, a reveal goes there at once, then the box fades in`(
  ) throws {
    let stage = try Stage(Self.boxes, lessMotion: true)
    stage.view.following = .person

    let added = try Self.land(adding: ["new": Point(x: 1500, y: 0)], on: stage)
    stage.arrival.move(to: 0.125)

    #expect(!stage.view.isGliding)
    let box = try Self.frame(of: "new", in: added)
    #expect(Self.holds(stage.view.visibleArea, box))
    let new = try ItemIdentifier(validating: "new")
    let look = try #require(stage.view.drawing.looks[new])
    #expect(look.scale == 1)
    #expect(look.opacity > 0 && look.opacity < 1)
    stage.close()
  }

  @Test
  func `added items too far apart for the window zoom out to show them with what was in view`(
  ) throws {
    let stage = try Stage(Self.boxes, lessMotion: true)
    stage.view.following = .person
    let before = stage.view.visibleArea

    let added = try Self.land(
      adding: ["left": Point(x: -1500, y: 0), "right": Point(x: 2000, y: 0)],
      on: stage,
    )

    let shown = stage.view.visibleArea
    #expect(stage.view.magnification < 1)
    #expect(Self.holds(shown, before), "\(shown) lost \(before)")
    #expect(try Self.holds(shown, Self.frame(of: "left", in: added)))
    #expect(try Self.holds(shown, Self.frame(of: "right", in: added)))
    stage.close()
  }

  @Test
  func `a reveal of a box partly in view moves nothing`() throws {
    let stage = try Stage(Self.boxes, lessMotion: true)
    stage.view.following = .person
    let edge = stage.view.visibleArea.maxX
    let before = stage.view.visibleArea

    try Self.land(adding: ["new": Point(x: edge - 50, y: 0)], on: stage)

    #expect(stage.view.visibleArea == before)
    stage.close()
  }

  @Test
  func `a change handed with a scene that lacks its items moves nothing, then or later`(
  ) throws {
    let stage = try Stage(Self.boxes, lessMotion: true)
    stage.view.following = .person
    let change = try OutsideChange(
      number: 1,
      from: Self.diagram(),
      to: Self.diagram(adding: ["new": Point(x: 1500, y: 0)]),
    )
    try stage.view.show(Self.scene(adding: ["other": Point(x: 0, y: 400)]), change: change)
    let before = stage.view.visibleArea

    stage.view.scene = try Self.scene(adding: ["new": Point(x: 1500, y: 0)])

    #expect(stage.view.visibleArea == before)
    stage.close()
  }

  @Test
  func `as it opened, a box past the edge of a drawing wider than the window glides into view`(
  ) throws {
    let stage = try Stage(Self.boxes)
    try #require(stage.view.following == .opening)
    try #require(
      CanvasArea.rect(around: Self.scene(adding: ["new": Point(x: 1500, y: 0)])).width
        > Stage.size.width,
    )

    let added = try Self.land(adding: ["new": Point(x: 1500, y: 0)], on: stage)
    #expect(stage.view.isGliding)
    stage.hand.end()

    let box = try Self.frame(of: "new", in: added)
    #expect(Self.holds(stage.view.visibleArea, box), "\(stage.view.visibleArea)")
    #expect(abs(stage.view.magnification - 1) < 0.001)
    #expect(stage.view.following == .person)
    stage.close()
  }

  @Test
  func `as it opened, a box the opening placing shows moves nothing and the view stays as opened`(
  ) throws {
    let revealing = try Stage(Self.boxes, lessMotion: true)
    let plain = try Stage(Self.boxes, lessMotion: true)
    try #require(revealing.view.following == .opening)
    let added = try Self.land(adding: ["new": Point(x: 500, y: 100)], on: revealing)
    plain.view.scene = added

    #expect(revealing.view.following == .opening)
    #expect(revealing.view.visibleArea == plain.view.visibleArea)
    #expect(revealing.view.magnification == plain.view.magnification)
    revealing.close()
    plain.close()
  }

  @Test
  func `after Zoom to Fit, the view glides to the drawing fitted again, which shows the box`(
  ) throws {
    let stage = try Stage(Self.boxes)
    stage.zoom.zoomToFit()
    stage.hand.end()
    try #require(stage.view.following == .whole)

    let added = try Self.land(adding: ["new": Point(x: 1500, y: 0)], on: stage)
    try #require(stage.view.isGliding)
    stage.hand.end()

    #expect(!stage.view.isGliding)
    #expect(stage.view.following == .whole)
    let box = try Self.frame(of: "new", in: added)
    #expect(Self.holds(stage.view.visibleArea, box))
    stage.close()
  }
}
