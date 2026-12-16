import AppKit
import Testing
@testable import CanvasView

/// A pan as the person makes it, with two fingers or a mouse wheel, sent to the clip view as
/// a scroll to a place: the system's own gestures are left to the person's hands, and what
/// is pinned here is where a pan may go and the range AppKit is given
/// (`CanvasScrollRangeTests`).
@MainActor
struct CanvasPanTests {
  /// A way the room travels over the drawing: up shows more of what is above it.
  enum Way: CaseIterable, CustomTestStringConvertible {
    case upward
    case downward
    case leftward
    case rightward
    case upAndLeft
    case upAndRight
    case downAndLeft
    case downAndRight

    /// The room's travel for one point of pan, across and down.
    var travel: CGVector {
      switch self {
      case .upward: CGVector(dx: 0, dy: -1)
      case .downward: CGVector(dx: 0, dy: 1)
      case .leftward: CGVector(dx: -1, dy: 0)
      case .rightward: CGVector(dx: 1, dy: 0)
      case .upAndLeft: CGVector(dx: -1, dy: -1)
      case .upAndRight: CGVector(dx: 1, dy: -1)
      case .downAndLeft: CGVector(dx: -1, dy: 1)
      case .downAndRight: CGVector(dx: 1, dy: 1)
      }
    }

    var testDescription: String {
      "\(self)"
    }
  }

  /// Further than any limit, at any zoom.
  static let far: CGFloat = 1_000_000

  /// The middle of the limits on each axis.
  static func middle(of limits: RoamLimits) -> CGPoint {
    CGPoint(
      x: (limits.across.lowerBound + limits.across.upperBound) / 2,
      y: (limits.down.lowerBound + limits.down.upperBound) / 2,
    )
  }

  /// Where the room's start is when the view has been panned there.
  static func pan(
    _ view: CanvasScrollView,
    to origin: CGPoint,
  ) -> CGPoint {
    view.drawing.scroll(origin)
    return view.contentView.bounds.origin
  }

  @Test(arguments: Way.allCases, [0.5, 1] as [CGFloat])
  func `a pan inside the limits moves the drawing by the pan's distance, every way`(
    way: Way,
    zoom: CGFloat,
  ) throws {
    let view = CanvasScrollView.laidOut(width: 330, height: 170, insets: CanvasRoamTests.bars)
    view.magnification = zoom
    let limits = try #require(RoamLimits(of: view))
    let start = Self.pan(view, to: Self.middle(of: limits))
    // 100 points on screen: inside the limits from their middle, at either zoom.
    let expected = CGPoint(
      x: start.x + way.travel.dx * 100 / zoom,
      y: start.y + way.travel.dy * 100 / zoom,
    )
    try #require(limits.overshoot(expected) == 0, "\(expected) is past the limits \(limits)")

    let rest = Self.pan(view, to: expected)

    #expect(limits.miss(rest, from: expected) < 0.01, "from \(start) it rests at \(rest)")
  }

  @Test(arguments: CanvasRoamTests.drawings, [0.1, 1, 4] as [CGFloat])
  func `a pan pushed far stops dead at the limit it heads for, and nowhere else`(
    drawing: CGSize,
    zoom: CGFloat,
  ) throws {
    let view = CanvasScrollView.laidOut(
      width: drawing.width,
      height: drawing.height,
      insets: CanvasRoamTests.bars,
    )
    view.magnification = zoom
    let limits = try #require(RoamLimits(of: view))

    for way in Way.allCases {
      let start = Self.pan(view, to: Self.middle(of: limits))
      let travel = way.travel

      let rest = Self.pan(
        view,
        to: CGPoint(x: start.x + travel.dx * Self.far, y: start.y + travel.dy * Self.far),
      )

      let expected = CGPoint(
        x: travel.dx == 0 ? start.x : limits.across.at(travel.dx < 0 ? .least : .greatest),
        y: travel.dy == 0 ? start.y : limits.down.at(travel.dy < 0 ? .least : .greatest),
      )
      #expect(
        limits.miss(rest, from: expected) < 0.5,
        "pushed \(way) from \(start) it rests at \(rest), not \(expected)",
      )
    }
  }

  @Test
  func `one swipe can move the canvas across and down at once`() {
    let view = CanvasScrollView.laidOut(width: 330, height: 170)

    #expect(!view.usesPredominantAxisScrolling)
  }
}
