import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A change from outside that adds nothing moves nothing: with Zoom to Fit off, the point under
/// the middle of the room and the range the canvas scrolls over stay as they were, all through
/// the motion of what it removed; after Zoom to Fit the drawing is fitted again, as for any new
/// scene.
@MainActor
struct CanvasOutsideChangeDriftTests {
  private typealias Stage = ArrivalStage

  /// The boxes with one more inside their bounds, which the changes below act on, so the
  /// drawing keeps its size.
  private static func diagram() throws -> Diagram {
    try Stage.diagram(adding: ["inner": Point(x: 120, y: 90)])
  }

  /// Changes from outside to the inner box that add nothing, by what they do.
  nonisolated static let changes: [(String, @Sendable (Diagram) throws -> Diagram)] = [
    ("a renamed box", { diagram in
      var box = try #require(diagram.shapes.first { $0.id.rawValue == "inner" })
      box.title = "Renamed"
      return try diagram.applying([.changeShape(box)])
    }),
    ("a removed box", { diagram in
      try diagram.applying([.remove(ItemIdentifier(validating: "inner"))])
    }),
    ("a moved box", { diagram in
      try diagram.applying([.move(
        ItemIdentifier(validating: "inner"),
        to: DiagramPosition(point: Point(x: 150, y: 110), isPlacedByPerson: true),
      )])
    }),
  ]

  /// How the canvas follows sizes with Zoom to Fit off: as it opened, and where the person left
  /// it after a pan.
  private nonisolated static let followings: [CanvasScrollView.Following] = [.opening, .person]

  /// Moments, in seconds, of the motion of a change: the arrows' beat and the boxes', mid-way and
  /// at the end, and an altered box's cross-fade and ring, mid-way and at the end.
  private nonisolated static let moments = [
    0,
    0.075,
    0.125,
    0.15,
    0.25,
    0.35,
    0.475,
    0.6,
    0.8,
    1.15,
  ]

  /// The point under the middle of the room, the range the canvas scrolls over and the zoom.
  private struct Place: Equatable {
    let middle: CGPoint
    let range: CGRect
    let zoom: CGFloat

    @MainActor
    init(_ view: CanvasScrollView) {
      middle = view.pointUnderMiddle
      range = view.contentView.documentRect
      zoom = view.magnification
    }
  }

  /// Where the stage shows the drawing at each moment of the motion under way and after its end.
  private static func places(of stage: Stage) -> [Place] {
    var places = [Place(stage.view)]
    for seconds in moments {
      stage.arrival.move(to: seconds)
      places.append(Place(stage.view))
    }
    stage.arrival.end()
    places.append(Place(stage.view))
    return places
  }

  @Test(arguments: changes, followings)
  func `a change that adds nothing keeps the point under the middle and the scroll range`(
    change: (String, @Sendable (Diagram) throws -> Diagram),
    following: CanvasScrollView.Following,
  ) throws {
    let before = try Self.diagram()
    let stage = try Stage(before)
    if following == .person {
      stage.view.following = .person
      stage.view.contentView.scroll(to: CGPoint(x: 60, y: 30))
      stage.view.reflectScrolledClipView(stage.view.contentView)
    }
    let middle = stage.view.pointUnderMiddle
    let range = stage.view.contentView.documentRect
    let zoom = stage.view.magnification

    try stage.view.land(from: before, to: change.1(before), number: 1)

    #expect(stage.view.pointUnderMiddle == middle, "\(change.0)")
    #expect(stage.view.contentView.documentRect == range, "\(change.0)")
    #expect(stage.view.magnification == zoom)
    for place in Self.places(of: stage) {
      #expect(place.middle == middle, "\(change.0)")
      #expect(place.range == range, "\(change.0)")
      #expect(place.zoom == zoom)
    }
    #expect(stage.view.following == following)
    #expect(!stage.view.isGliding)
    stage.close()
  }

  @Test(arguments: changes)
  func `after Zoom to Fit, a change that adds nothing is fitted as any new scene is`(
    change: (String, @Sendable (Diagram) throws -> Diagram),
  ) throws {
    let before = try Self.diagram()
    let after = try change.1(before)
    let changed = try Stage(before)
    let plain = try Stage(before)
    for stage in [changed, plain] {
      stage.view.showWhole()
      stage.glide.end()
    }
    try #require(changed.view.following == .whole)

    changed.view.land(from: before, to: after, number: 1)
    plain.view.scene = DiagramScene(diagram: after, measurer: CoreTextMeasurer())

    #expect(changed.view.following == .whole)
    #expect(changed.view.visibleArea == plain.view.visibleArea, "\(change.0)")
    #expect(changed.view.magnification == plain.view.magnification, "\(change.0)")
    #expect(!changed.view.isGliding)
    changed.close()
    plain.close()
  }

  /// Changes from outside to a box on the drawing's edge that add nothing but change the
  /// drawing's size, by what they do.
  nonisolated static let edgeChanges: [(String, @Sendable (Diagram) throws -> Diagram)] = [
    ("the bottom box removed", { diagram in
      try diagram.applying([.remove(ItemIdentifier(validating: "c"))])
    }),
    ("the top-left and the bottom boxes removed", { diagram in
      try diagram.applying([
        .remove(ItemIdentifier(validating: "a")),
        .remove(ItemIdentifier(validating: "c")),
      ])
    }),
    ("the right box moved further out", { diagram in
      try diagram.applying([.move(
        ItemIdentifier(validating: "b"),
        to: DiagramPosition(point: Point(x: 700, y: 0), isPlacedByPerson: true),
      )])
    }),
  ]

  @Test(arguments: edgeChanges)
  func `a change that resizes the drawing holds the view as the person's own new scene does`(
    change: (String, @Sendable (Diagram) throws -> Diagram),
  ) throws {
    let before = try Self.diagram()
    let after = try change.1(before)
    let changed = try Stage(before)
    let plain = try Stage(before)
    for stage in [changed, plain] {
      stage.view.following = .person
      stage.view.contentView.scroll(to: CGPoint(x: 60, y: 30))
      stage.view.reflectScrolledClipView(stage.view.contentView)
    }

    changed.view.land(from: before, to: after, number: 1)
    plain.view.scene = DiagramScene(diagram: after, measurer: CoreTextMeasurer())

    #expect(changed.view.pointUnderMiddle == plain.view.pointUnderMiddle, "\(change.0)")
    #expect(changed.view.contentView.documentRect == plain.view.contentView.documentRect)
    #expect(changed.view.magnification == plain.view.magnification)
    #expect(!changed.view.isGliding)
    for place in Self.places(of: changed) {
      #expect(place == Place(plain.view), "\(change.0)")
    }
    changed.close()
    plain.close()
  }

  @Test(arguments: edgeChanges)
  func `after Zoom to Fit, a change that resizes the drawing glides to the new fit, then holds`(
    change: (String, @Sendable (Diagram) throws -> Diagram),
  ) throws {
    let before = try Self.diagram()
    let after = try change.1(before)
    let changed = try Stage(before)
    let plain = try Stage(before)
    for stage in [changed, plain] {
      stage.view.showWhole()
      stage.glide.end()
    }

    changed.view.land(from: before, to: after, number: 1)
    plain.view.scene = DiagramScene(diagram: after, measurer: CoreTextMeasurer())
    try #require(changed.view.isGliding, "\(change.0)")
    changed.glide.end()

    #expect(changed.view.following == .whole)
    #expect(!changed.view.isGliding)
    for place in Self.places(of: changed) {
      #expect(place == Place(plain.view), "\(change.0)")
    }
    #expect(changed.view.visibleArea == plain.view.visibleArea, "\(change.0)")
    changed.close()
    plain.close()
  }
}
