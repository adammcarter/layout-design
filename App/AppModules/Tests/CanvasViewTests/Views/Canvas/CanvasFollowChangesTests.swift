import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// With the zoom following changes, a change from outside moves the view, at the zoom it has, by
/// the least pan that shows whole what the change added or altered; off, nothing new happens.
@MainActor
struct CanvasFollowChangesTests {
  /// A canvas over boxes in an 800 by 600 window that is never shown, the zoom that reads it, and
  /// the hands that play its glides and its motions.
  @MainActor
  private struct Stage {
    static let size = CGSize(width: 800, height: 600)

    let view: CanvasScrollView
    let zoom: CanvasZoom
    let window: NSWindow
    let hand: GlideHand
    let arrival: GlideHand

    init(
      _ diagram: Diagram,
      following: Bool = true,
      lessMotion: Bool = false,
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
      zoom.followsChanges = following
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
      self.arrival = arrival
    }

    /// Whether the window shows the named shape whole.
    func showsWhole(_ name: String) throws -> Bool {
      let frame = try #require(view.scene.shapes.first { $0.id.rawValue == name }).frame
      let area = view.visibleArea
      return frame.minX >= area.minX - 0.5 && frame.maxX <= area.maxX + 0.5
        && frame.minY >= area.minY - 0.5 && frame.maxY <= area.maxY + 0.5
    }

    func close() {
      window.close()
    }
  }

  /// Three boxes the window shows, one just past its right edge and one far to the right.
  static let boxes: [String: Point] = [
    "a": Point(x: 0, y: 0),
    "b": Point(x: 300, y: 0),
    "c": Point(x: 0, y: 200),
    "near": Point(x: 850, y: 0),
    "far": Point(x: 1500, y: 0),
  ]

  private static func diagram(
    adding added: [String: Point] = [:],
    leavingOut left: Set<String> = [],
  ) throws -> Diagram {
    try DragStage.boxes(boxes.merging(added) { first, _ in
      first
    }
    .filter { name, _ in
      !left.contains(name)
    })
  }

  /// The diagram with the named box given a new title.
  private static func renaming(
    _ name: String,
    in diagram: Diagram,
  ) throws -> Diagram {
    var shape = try #require(diagram.shapes.first { $0.id.rawValue == name })
    shape.title = "Renamed"
    return try diagram.applying([.changeShape(shape)])
  }

  /// The diagram with a plain arrow from one box to another.
  private static func connecting(
    _ from: String,
    to end: String,
    in diagram: Diagram,
  ) throws -> Diagram {
    try diagram.applying([
      .addConnector(DiagramConnector(
        id: ItemIdentifier(validating: "\(from)--\(end)"),
        from: ItemIdentifier(validating: from),
        to: ItemIdentifier(validating: end),
        label: "",
        subtitle: "",
        line: DiagramStroke(color: nil, width: 1, pattern: .solid),
        startHead: nil,
        endHead: .filled,
        badge: nil,
        isCrossedOut: false,
        presetName: nil,
      )),
    ])
  }

  @Test
  func `a zoom does not follow changes until told to`() {
    #expect(!CanvasZoom().followsChanges)
  }

  @Test
  func `off, a rename out of view moves nothing and is counted, as before`() throws {
    let stage = try Stage(Self.diagram(), following: false)
    let shown = stage.view.visibleArea
    let before = try Self.diagram()

    try stage.view.land(from: before, to: Self.renaming("far", in: before), number: 1)

    #expect(!stage.view.isGliding)
    #expect(stage.view.visibleArea == shown)
    #expect(stage.zoom.unseenChanges == 1)
    stage.close()
  }

  @Test
  func `on, a rename out of view glides there at the same zoom, then the motion plays`() throws {
    let stage = try Stage(Self.diagram())
    let zoom = stage.view.magnification
    let before = try Self.diagram()

    try stage.view.land(from: before, to: Self.renaming("far", in: before), number: 1)

    #expect(stage.view.isGliding)
    #expect(!stage.arrival.isHolding)
    stage.hand.end()
    #expect(stage.arrival.isHolding)
    #expect(try stage.showsWhole("far"))
    #expect(stage.view.magnification == zoom)
    stage.close()
  }

  @Test
  func `on, what it shows is not counted by the changes chip nor rings twice`() throws {
    let stage = try Stage(Self.diagram())
    let before = try Self.diagram()

    try stage.view.land(from: before, to: Self.renaming("far", in: before), number: 1)

    #expect(stage.zoom.unseenChanges == 0)
    #expect(!stage.view.unseen.hasRings)
    stage.hand.end()
    #expect(stage.zoom.unseenChanges == 0)
    #expect(!stage.view.unseen.hasRings)
    stage.close()
  }

  @Test
  func `on, an added box partly in view is moved wholly into view`() throws {
    let stage = try Stage(Self.diagram(), lessMotion: true)
    let edge = stage.view.visibleArea.maxX
    let added = ["new": Point(x: edge - 50, y: 0)]

    try stage.view.land(from: Self.diagram(), to: Self.diagram(adding: added), number: 1)

    #expect(try stage.showsWhole("new"))
    stage.close()
  }

  @Test
  func `on, an added arrow shows both its boxes whole`() throws {
    let stage = try Stage(Self.diagram(), lessMotion: true)
    try #require(try !stage.showsWhole("near"))
    let before = try Self.diagram()

    try stage.view.land(from: before, to: Self.connecting("b", to: "near", in: before), number: 1)

    #expect(try stage.showsWhole("b"))
    #expect(try stage.showsWhole("near"))
    stage.close()
  }

  @Test(arguments: [
    "a rename in view",
    "a removal only",
  ])
  func `on, a change with nothing to show out of view moves nothing`(kind: String) throws {
    let stage = try Stage(Self.diagram(), lessMotion: true)
    let shown = stage.view.visibleArea
    let before = try Self.diagram()
    let after = try kind == "a rename in view"
      ? Self.renaming("b", in: before)
      : Self.diagram(leavingOut: ["far"])

    stage.view.land(from: before, to: after, number: 1)

    #expect(stage.view.visibleArea == shown)
    stage.close()
  }

  @Test
  func `on, a redraw of more than twenty items moves the view as it does off`() throws {
    let following = try Stage(BigDiagram.diagram(), lessMotion: true)
    let plain = try Stage(BigDiagram.diagram(), following: false, lessMotion: true)
    let renamed = Set(0 ..< 30)

    for stage in [following, plain] {
      try stage.view.land(
        from: BigDiagram.diagram(),
        to: BigDiagram.diagram(renaming: renamed),
        number: 1,
      )
    }

    let change = try OutsideChange(
      number: 1,
      from: BigDiagram.diagram(),
      to: BigDiagram.diagram(renaming: renamed),
    )
    try #require(change.difference.shapes.changed.count > 20)
    #expect(following.view.visibleArea == plain.view.visibleArea)
    #expect(following.view.magnification == plain.view.magnification)
    following.close()
    plain.close()
  }

  @Test
  func `on, with less motion the view is placed at once`() throws {
    let stage = try Stage(Self.diagram(), lessMotion: true)
    let before = try Self.diagram()

    try stage.view.land(from: before, to: Self.renaming("far", in: before), number: 1)

    #expect(!stage.view.isGliding)
    #expect(!stage.hand.isHolding)
    #expect(try stage.showsWhole("far"))
    stage.close()
  }

  @Test
  func `the person's own zoom leaves it on, and it follows at that zoom`() throws {
    let stage = try Stage(Self.diagram(), lessMotion: true)
    stage.zoom.zoom(to: 2)
    try #require(stage.view.magnification == 2)
    let before = try Self.diagram()

    try stage.view.land(from: before, to: Self.renaming("far", in: before), number: 1)

    #expect(stage.zoom.followsChanges)
    #expect(stage.view.magnification == 2)
    #expect(try stage.showsWhole("far"))
    stage.close()
  }
}
