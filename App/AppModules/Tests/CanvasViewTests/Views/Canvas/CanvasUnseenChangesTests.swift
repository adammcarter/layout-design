import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// Changes from outside to the content of items the person cannot see are counted on the zoom
/// until the items come into view, and the zoom's request shows them, gliding there.
@MainActor
struct CanvasUnseenChangesTests {
  /// A canvas over boxes in an 800 by 600 window that is never shown, the zoom that reads it, and
  /// the hand that plays its glides.
  @MainActor
  private struct Stage {
    static let size = CGSize(width: 800, height: 600)

    let view: CanvasScrollView
    let zoom: CanvasZoom
    let window: NSWindow
    let hand: GlideHand

    init(
      _ diagram: Diagram,
      lessMotion: Bool = true,
    ) {
      let scene = DiagramScene(diagram: diagram, measurer: CoreTextMeasurer())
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
      view.following = .person
      self.view = view
      self.zoom = zoom
      self.window = window
      self.hand = hand
    }

    func close() {
      window.close()
    }
  }

  /// Three boxes the window shows and one far to the right that it does not.
  static let boxes: [String: Point] = [
    "a": Point(x: 0, y: 0),
    "b": Point(x: 300, y: 0),
    "c": Point(x: 0, y: 200),
    "far": Point(x: 1500, y: 0),
  ]

  private static func diagram(adding added: [String: Point] = [:]) throws -> Diagram {
    try DragStage.boxes(boxes.merging(added) { first, _ in
      first
    })
  }

  /// The diagram with the named box given a new title.
  private static func renaming(
    _ name: String,
    in diagram: Diagram,
    to title: String = "Renamed",
  ) throws -> Diagram {
    var shape = try #require(diagram.shapes.first { $0.id.rawValue == name })
    shape.title = title
    return try diagram.applying([.changeShape(shape)])
  }

  private static func frame(
    of name: String,
    in scene: DiagramScene,
  ) throws -> Rect {
    try #require(scene.shapes.first { $0.id.rawValue == name }).frame
  }

  @Test(arguments: [("far", 1), ("a", 0)])
  func `a rename out of view counts one change, one in view none`(
    name: String,
    count: Int,
  ) throws {
    let stage = try Stage(Self.diagram())
    let before = try Self.diagram()

    try stage.view.land(from: before, to: Self.renaming(name, in: before), number: 1)

    #expect(stage.zoom.unseenChanges == count)
    stage.close()
  }

  @Test
  func `showing them glides to the changed box and the count returns to nothing`() throws {
    let stage = try Stage(Self.diagram(), lessMotion: false)
    let before = try Self.diagram()
    let scene = try stage.view.land(from: before, to: Self.renaming("far", in: before), number: 1)
    try #require(stage.zoom.unseenChanges == 1)
    let zoom = stage.view.magnification

    stage.zoom.showUnseenChanges()

    #expect(stage.view.isGliding)
    #expect(stage.zoom.unseenChanges == 0)
    stage.hand.end()
    #expect(try stage.view.visibleArea.intersects(Self.frame(of: "far", in: scene)))
    #expect(stage.view.magnification <= zoom)
    stage.close()
  }

  @Test
  func `with less motion, showing them goes to the changed box at once, which then rings`(
  ) throws {
    let stage = try Stage(Self.diagram())
    let before = try Self.diagram()
    let scene = try stage.view.land(from: before, to: Self.renaming("far", in: before), number: 1)
    try #require(stage.zoom.unseenChanges == 1)

    stage.zoom.showUnseenChanges()

    #expect(!stage.view.isGliding)
    #expect(!stage.hand.isHolding)
    #expect(stage.zoom.unseenChanges == 0)
    #expect(try stage.view.visibleArea.intersects(Self.frame(of: "far", in: scene)))
    #expect(stage.view.unseen.hasRings)
    #expect(stage.view.unseenLink != nil)
    stage.close()
  }

  @Test
  func `scrolling the changed box into view counts it no more`() throws {
    let stage = try Stage(Self.diagram())
    let before = try Self.diagram()
    try stage.view.land(from: before, to: Self.renaming("far", in: before), number: 1)
    try #require(stage.zoom.unseenChanges == 1)

    var shown = stage.view.contentView.bounds
    shown.origin.x += 1000
    stage.view.contentView.scroll(to: shown.origin)
    stage.view.reflectScrolledClipView(stage.view.contentView)

    #expect(stage.zoom.unseenChanges == 0)
    stage.close()
  }

  @Test
  func `the person's own edit or removal of the changed box counts it no more`() throws {
    let edited = try Stage(Self.diagram())
    let removed = try Stage(Self.diagram())
    let before = try Self.diagram()
    let after = try Self.renaming("far", in: before)
    edited.view.land(from: before, to: after, number: 1)
    removed.view.land(from: before, to: after, number: 1)
    try #require(edited.zoom.unseenChanges == 1)
    try #require(removed.zoom.unseenChanges == 1)

    edited.view.scene = try DiagramScene(
      diagram: Self.renaming("far", in: after, to: "Mine"),
      measurer: CoreTextMeasurer(),
    )
    removed.view.scene = try DiagramScene(
      diagram: after.applying([.remove(ItemIdentifier(validating: "far"))]),
      measurer: CoreTextMeasurer(),
    )

    #expect(edited.zoom.unseenChanges == 0)
    #expect(removed.zoom.unseenChanges == 0)
    edited.close()
    removed.close()
  }

  @Test
  func `a selection of the person's own leaves the count as it is`() throws {
    let stage = try Stage(Self.diagram())
    let before = try Self.diagram()
    let after = try Self.renaming("far", in: before)
    let scene = stage.view.land(from: before, to: after, number: 1)
    try #require(stage.zoom.unseenChanges == 1)

    var selected = scene
    selected.shapes = selected.shapes.map { shape in
      var shape = shape
      shape.isSelected = true
      return shape
    }
    stage.view.scene = selected

    #expect(stage.zoom.unseenChanges == 1)
    stage.close()
  }

  @Test
  func `a box added out of view still glides into view by itself and is not counted`() throws {
    let stage = try Stage(Self.diagram(), lessMotion: false)

    try stage.view.land(
      from: Self.diagram(),
      to: Self.diagram(adding: ["new": Point(x: 0, y: 1500)]),
      number: 1,
    )

    #expect(stage.view.isGliding)
    #expect(stage.zoom.unseenChanges == 0)
    stage.close()
  }

  @Test
  func `a redraw counts each box whose content it changed out of view`() throws {
    let renamed = Set((1 ... 5).flatMap { row in
      (5 ... 9).map { column in
        row * 10 + column
      }
    })
    let before = try BigDiagram.diagram()
    let after = try BigDiagram.diagram(renaming: renamed)
    let stage = Stage(before)
    try #require(
      CanvasMotion(
        from: stage.view.scene,
        to: DiagramScene(diagram: after, measurer: CoreTextMeasurer()),
        difference: DiagramDifference(from: before, to: after),
        arriving: [],
      ).isRedraw,
    )

    let scene = stage.view.land(from: before, to: after, number: 1)

    let shown = stage.view.visibleArea
    let outOfView = try renamed.filter { index in
      try !Self.frame(of: "box\(index)", in: scene).intersects(shown)
    }
    try #require(outOfView.count > 20)
    #expect(stage.zoom.unseenChanges == outOfView.count)
    stage.close()
  }
}
