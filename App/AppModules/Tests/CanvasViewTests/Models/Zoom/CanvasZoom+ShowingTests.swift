import AppKit
import CoreBehaviour
import CoreGeometry
import Testing
@testable import CanvasView

/// Zooming to show a rectangle of the scene, as Zoom to Selection does: as large as fits in
/// the room the window's bars leave, with the margin Zoom to Fit leaves round the drawing,
/// within the zoom limits, the rectangle's middle in the middle of the room as far as the
/// canvas may scroll. In no window, so it happens at once.
@MainActor
struct CanvasZoomShowingTests {
  /// A rectangle to show and the zoom it is shown at.
  struct Showing: CustomTestStringConvertible, Sendable {
    let name: String
    let drawing: CGSize
    let area: Rect
    let topInset: CGFloat
    let zoom: CGFloat

    var testDescription: String {
      name
    }
  }

  /// The room left round a scene's bounds, which Zoom to Fit leaves round the drawing.
  private static let margin = 40.0

  nonisolated static let showings = [
    // 400 + 80 across fills the 800 of room: 800 / 480.
    Showing(
      name: "a wide rectangle fills the room's width",
      drawing: CGSize(width: 3200, height: 2400),
      area: Rect(x: 1000, y: 700, width: 400, height: 100),
      topInset: 0,
      zoom: 800.0 / 480,
    ),
    // 820 + 80 down fills the 600 of room: 600 / 900.
    Showing(
      name: "a tall rectangle fills the room's height",
      drawing: CGSize(width: 3200, height: 2400),
      area: Rect(x: 500, y: 300, width: 100, height: 820),
      topInset: 0,
      zoom: 600.0 / 900,
    ),
    Showing(
      name: "a small rectangle stops at 400%",
      drawing: CGSize(width: 3200, height: 2400),
      area: Rect(x: 1500, y: 1000, width: 20, height: 10),
      topInset: 0,
      zoom: 4,
    ),
    Showing(
      name: "a huge rectangle stops at 10%",
      drawing: CGSize(width: 16000, height: 12000),
      area: Rect(x: 100, y: 100, width: 15000, height: 11000),
      topInset: 0,
      zoom: 0.1,
    ),
    // Under a 52 point bar the room is 548 high: 548 / 480, not 600 / 480.
    Showing(
      name: "under the title bar the room is what is below it",
      drawing: CGSize(width: 3200, height: 2400),
      area: Rect(x: 1000, y: 700, width: 400, height: 400),
      topInset: 52,
      zoom: 548.0 / 480,
    ),
  ]

  private static func isClose(
    _ value: CGFloat,
    _ expected: CGFloat,
  ) -> Bool {
    abs(value - expected) < 0.01
  }

  /// A canvas of the drawing size in an 800 by 600 view under the bar, read by a zoom.
  private static func canvas(
    drawing: CGSize,
    topInset: CGFloat = 0,
    room: CGSize = CGSize(width: 800, height: 600),
  ) -> (zoom: CanvasZoom, view: CanvasScrollView) {
    let view = CanvasScrollView.laidOut(
      width: drawing.width,
      height: drawing.height,
      in: room,
      insets: NSEdgeInsets(top: topInset, left: 0, bottom: 0, right: 0),
    )
    let zoom = CanvasZoom()
    zoom.attach(to: view)
    return (zoom, view)
  }

  /// Where a scene point is in the drawing: the drawing starts a margin before the bounds,
  /// which for these scenes start at the origin.
  private static func drawingPoint(_ point: Point) -> CGPoint {
    CGPoint(x: point.x + margin, y: point.y + margin)
  }

  /// The part of the drawing in the room the window's bars leave.
  private static func room(of view: CanvasScrollView) -> CGRect {
    let shown = view.contentView.bounds
    let insets = view.contentInsets
    let zoom = view.magnification
    return CGRect(
      x: shown.minX + insets.left / zoom,
      y: shown.minY + insets.top / zoom,
      width: (view.bounds.width - insets.left - insets.right) / zoom,
      height: (view.bounds.height - insets.top - insets.bottom) / zoom,
    )
  }

  @Test(arguments: showings)
  func `the rectangle is shown in the middle of the room, as large as fits with the margin`(
    showing: Showing,
  ) {
    let (zoom, view) = Self.canvas(drawing: showing.drawing, topInset: showing.topInset)
    let middle = Self.drawingPoint(showing.area.center)

    zoom.zoom(toShow: showing.area)

    let seen = view.pointUnderMiddle
    #expect(Self.isClose(view.magnification, showing.zoom), "at \(view.magnification)")
    #expect(Self.isClose(zoom.scale, showing.zoom))
    #expect(Self.isClose(seen.x, middle.x), "\(seen), not \(middle)")
    #expect(Self.isClose(seen.y, middle.y), "\(seen), not \(middle)")
  }

  @Test(arguments: showings.filter { showing in
    showing.zoom > 0.1 && showing.zoom < 4
  })
  func `the rectangle and its margin fit the room, touching it on one axis`(showing: Showing) {
    let (zoom, view) = Self.canvas(drawing: showing.drawing, topInset: showing.topInset)

    zoom.zoom(toShow: showing.area)

    let room = Self.room(of: view)
    let grown = CGRect(
      origin: Self.drawingPoint(showing.area.origin),
      size: CGSize(width: showing.area.size.width, height: showing.area.size.height),
    ).insetBy(dx: -Self.margin, dy: -Self.margin)
    #expect(room.insetBy(dx: -0.01, dy: -0.01).contains(grown), "\(grown) in \(room)")
    #expect(Self.isClose(grown.width, room.width) || Self.isClose(grown.height, room.height))
  }

  /// A rectangle at an edge of the drawing, in a room of a size.
  struct Edge: CustomTestStringConvertible, Sendable {
    let name: String
    let room: CGSize
    let area: Rect
    /// Whether the room would leave less of the drawing than the canvas keeps in it, were the
    /// rectangle in its middle.
    let isHeld: Bool

    var testDescription: String {
      name
    }
  }

  nonisolated static let edges = [
    Edge(
      name: "a box at the drawing's top-left corner sits in the middle",
      room: CGSize(width: 800, height: 600),
      area: Rect(x: 0, y: 0, width: 100, height: 40),
      isHeld: false,
    ),
    // At 800 / 2080 the room is 416 high and would show 253 of the drawing below its middle,
    // under the 312 (120 points) the canvas keeps in the room.
    Edge(
      name: "a strip along the drawing's top in a short window goes as far as the canvas may",
      room: CGSize(width: 800, height: 160),
      area: Rect(x: 0, y: 0, width: 2000, height: 10),
      isHeld: true,
    ),
  ]

  @Test(arguments: edges)
  func `a rectangle at the drawing's edge is shown whole, as near the middle as scrolling allows`(
    edge: Edge,
  ) throws {
    let (zoom, view) = Self.canvas(
      drawing: CGSize(width: 3200, height: 2400),
      room: edge.room,
    )
    let middle = Self.drawingPoint(edge.area.center)

    zoom.zoom(toShow: edge.area)

    let scale = view.magnification
    let limits = try #require(RoamLimits(of: view))
    let centred = CGPoint(
      x: middle.x - edge.room.width / 2 / scale,
      y: middle.y - edge.room.height / 2 / scale,
    )
    let expected = limits.clamped(centred)
    try #require((limits.miss(centred, from: expected) > 1) == edge.isHeld)
    let origin = view.contentView.bounds.origin
    #expect(limits.miss(origin, from: expected) < 0.5, "\(origin), not \(expected)")
    let area = CGRect(
      origin: Self.drawingPoint(edge.area.origin),
      size: CGSize(width: edge.area.size.width, height: edge.area.size.height),
    )
    let room = Self.room(of: view)
    #expect(room.insetBy(dx: -0.01, dy: -0.01).contains(area), "\(area) in \(room)")
  }

  @Test
  func `after showing a rectangle the view is the person's: a new window size keeps it`(
  ) throws {
    let (zoom, view) = Self.canvas(drawing: CGSize(width: 3200, height: 2400))
    try #require(view.following == .opening)
    let area = Rect(x: 1000, y: 700, width: 400, height: 100)

    zoom.zoom(toShow: area)
    let shown = view.pointUnderMiddle
    view.resize(to: CGSize(width: 600, height: 600))

    #expect(view.following == .person)
    #expect(Self.isClose(view.magnification, 800.0 / 480))
    #expect(Self.isClose(view.contentView.bounds.minY + 300 / view.magnification, shown.y))
  }

  @Test
  func `a zoom with no canvas shows no rectangle and reads 100%`() {
    let zoom = CanvasZoom()

    zoom.zoom(toShow: Rect(x: 0, y: 0, width: 10, height: 10))

    #expect(zoom.scale == 1)
  }
}
