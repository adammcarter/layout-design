import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// Changes from outside that land within `FollowedBurst.window` of each other count together for
/// a canvas following changes: when all they follow fits the room clear of the bars, the view
/// pans by the least that shows it all, never zooming; else it shows the newest change alone.
@MainActor
struct CanvasFollowBurstTests {
  /// A time a test moves by hand.
  @MainActor
  private final class Moment {
    var now = ContinuousClock.now
  }

  /// A canvas over boxes `a`, `b` and `c` in a 900 by 450 window that is never shown, with a
  /// 52 point toolbar along the top and a 60 point strip of floating bars along the bottom,
  /// following changes with less motion, so each move happens at once.
  @MainActor
  private struct Stage {
    static let size = CGSize(width: 900, height: 450)

    /// The boxes, with `floor` far below them so the view has room to pan down, and more added
    /// at the places given.
    static func diagram(adding added: [String: Point] = [:]) throws -> Diagram {
      try ArrivalStage.diagram(adding: added.merging(["floor": Point(x: 0, y: 900)]) { first, _ in
        first
      })
    }

    let view: CanvasScrollView
    let window: NSWindow
    let arrival: GlideHand
    let zoom: CanvasZoom
    let moment = Moment()

    init(fitted: Bool = false) throws {
      let scene = try DiagramScene(diagram: Self.diagram(), measurer: CoreTextMeasurer())
      let view = CanvasScrollView(scene: scene, drawing: AtOnceDrawingView(scene: scene))
      view.isWindowSeen = { _ in
        true
      }
      view.automaticallyAdjustsContentInsets = false
      view.contentInsets = NSEdgeInsets(top: 52, left: 0, bottom: 0, right: 0)
      view.prefersLessMotion = {
        true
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
      zoom.followsChanges = true
      let arrival = GlideHand()
      view.arrivalPlayer = { moveTo, end in
        arrival.take(moveTo: moveTo, end: end)
      }
      window.setContentSize(Self.size)
      view.setFrameSize(Self.size)
      view.layoutSubtreeIfNeeded()
      view.coveredBottom = 60
      if fitted {
        view.showWhole()
      } else {
        view.following = .person
      }
      let moment = moment
      view.now = {
        moment.now
      }
      self.view = view
      self.window = window
      self.arrival = arrival
      self.zoom = zoom
    }

    /// The point of the diagram that puts a box's top left corner at the point of the scene.
    func diagramPoint(atScene point: Point) throws -> Point {
      let frame = try #require(view.scene.shapes.first { $0.id.rawValue == "a" }).frame
      return Point(x: point.x - frame.minX, y: point.y - frame.minY)
    }

    /// Hands over the change from one diagram to the other, plays it out and moves time on.
    func land(
      from before: Diagram,
      to after: Diagram,
      number: Int,
      after seconds: Int = 1,
    ) {
      moment.now = moment.now.advanced(by: .seconds(seconds))
      view.land(from: before, to: after, number: number)
      if arrival.isHolding {
        arrival.end()
      }
    }

    /// The named box's frame in the scene the canvas draws.
    func frame(of name: String) throws -> Rect {
      try #require(view.scene.shapes.first { $0.id.rawValue == name }).frame
    }

    /// Whether the room clear of the bars shows the named box whole, to half a point.
    func showsClear(_ name: String) throws -> Bool {
      let frame = try frame(of: name)
      let area = view.clearArea
      return frame.minX >= area.minX - 0.5 && frame.maxX <= area.maxX + 0.5
        && frame.minY >= area.minY - 0.5 && frame.maxY <= area.maxY + 0.5
    }

    func close() {
      window.close()
    }
  }

  /// The boxes with `top` added near the top of the clear room and `bottom` reaching past its
  /// foot, each placed by how far its top is below the clear room's top, in the scene's units,
  /// between `a` and `b`.
  private struct Burst {
    let base: Diagram
    let withTop: Diagram
    let withBoth: Diagram

    @MainActor
    init(
      on stage: Stage,
      top: Double,
      bottom: Double,
    ) throws {
      let clear = stage.view.clearArea
      let left = try stage.frame(of: "a").minX
      let topPoint = try stage.diagramPoint(atScene: Point(x: left + 150, y: clear.minY + top))
      let bottomPoint = try stage.diagramPoint(
        atScene: Point(x: left + 150, y: clear.minY + bottom),
      )
      base = try Stage.diagram()
      withTop = try Stage.diagram(adding: ["top": topPoint])
      withBoth = try Stage.diagram(adding: ["top": topPoint, "bottom": bottomPoint])
    }
  }

  /// A burst whose two boxes span 328 of the clear room's 338 units: the top one in view, the
  /// bottom one reaching 30 units past the room's foot.
  private static let fitting = (top: 40.0, bottom: 328.0)

  @Test
  func `a row at the top then a box at the bottom within the window both stay in the clear room`(
  ) throws {
    let stage = try Stage()
    let zoom = stage.view.magnification
    let burst = try Burst(on: stage, top: Self.fitting.top, bottom: Self.fitting.bottom)
    let shown = stage.view.clearArea

    stage.land(from: burst.base, to: burst.withTop, number: 1)
    try #require(stage.view.clearArea == shown)
    try #require(try stage.showsClear("top"))
    stage.land(from: burst.withTop, to: burst.withBoth, number: 2)

    #expect(try stage.showsClear("top"), "\(stage.view.clearArea)")
    #expect(try stage.showsClear("bottom"), "\(stage.view.clearArea)")
    #expect(stage.view.magnification == zoom)
    stage.close()
  }

  @Test
  func `a burst too tall for the clear room shows the newest change alone, as before`() throws {
    let stage = try Stage()
    let zoom = stage.view.magnification
    let burst = try Burst(on: stage, top: 40, bottom: 360)

    stage.land(from: burst.base, to: burst.withTop, number: 1)
    try #require(try stage.showsClear("top"))
    stage.land(from: burst.withTop, to: burst.withBoth, number: 2)

    let bottom = try stage.frame(of: "bottom")
    #expect(abs(stage.view.clearArea.maxY - (bottom.maxY + CanvasArea.margin)) < 0.5)
    #expect(try !stage.showsClear("top"))
    #expect(stage.view.magnification == zoom)
    stage.close()
  }

  @Test
  func `two changes further apart than the window follow each alone, as before`() throws {
    let stage = try Stage()
    let zoom = stage.view.magnification
    let burst = try Burst(on: stage, top: Self.fitting.top, bottom: Self.fitting.bottom)

    stage.land(from: burst.base, to: burst.withTop, number: 1)
    stage.land(from: burst.withTop, to: burst.withBoth, number: 2, after: 4)

    let bottom = try stage.frame(of: "bottom")
    #expect(abs(stage.view.clearArea.maxY - (bottom.maxY + CanvasArea.margin)) < 0.5)
    #expect(try !stage.showsClear("top"))
    #expect(stage.view.magnification == zoom)
    stage.close()
  }

  @Test
  func `a newest change already in view moves nothing, whatever the burst showed before`(
  ) throws {
    let stage = try Stage()
    let zoom = stage.view.magnification
    let burst = try Burst(on: stage, top: Self.fitting.top, bottom: Self.fitting.bottom)
    stage.land(from: burst.base, to: burst.withTop, number: 1)
    var origin = stage.view.contentView.bounds.origin
    origin.y += 100
    stage.view.contentView.scroll(to: origin)
    stage.view.reflectScrolledClipView(stage.view.contentView)
    try #require(try !stage.showsClear("top"))
    try #require(try stage.showsClear("c"))
    let shown = stage.view.clearArea
    var renamed = try #require(burst.withTop.shapes.first { $0.id.rawValue == "c" })
    renamed.title = "Renamed"

    try stage.land(
      from: burst.withTop,
      to: burst.withTop.applying([.changeShape(renamed)]),
      number: 2,
    )

    #expect(stage.view.clearArea == shown)
    #expect(stage.view.magnification == zoom)
    stage.close()
  }

  @Test
  func `a view following Zoom to Fit stays fitted through a burst`() throws {
    let stage = try Stage(fitted: true)
    let plain = try Stage(fitted: true)
    let burst = try Burst(on: stage, top: Self.fitting.top, bottom: Self.fitting.bottom)

    stage.land(from: burst.base, to: burst.withTop, number: 1)
    stage.land(from: burst.withTop, to: burst.withBoth, number: 2)
    plain.view.scene = DiagramScene(diagram: burst.withBoth, measurer: CoreTextMeasurer())

    #expect(stage.view.following == .whole)
    #expect(CanvasFollowGlideTests.isSame(stage.view.visibleArea, plain.view.visibleArea))
    #expect(stage.view.magnification == plain.view.magnification)
    stage.close()
    plain.close()
  }
}
