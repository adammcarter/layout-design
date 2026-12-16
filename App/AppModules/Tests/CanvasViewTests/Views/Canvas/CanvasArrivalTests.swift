import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// Items a change from outside added arrive: held back, undrawn, while the view glides to
/// them, then growing in as they fade in, their arrows drawing themselves once they are 60% in.
/// Both motions are played here by hand, with no clock.
@MainActor
struct CanvasArrivalTests {
  /// A canvas over boxes in an 800 by 600 window that is never shown, the zoom that reads it,
  /// and the hands that play its glides and its arrivals.
  @MainActor
  private struct Stage {
    static let size = CGSize(width: 800, height: 600)

    let view: CanvasScrollView
    let zoom: CanvasZoom
    let window: NSWindow
    let glide: GlideHand
    let arrival: GlideHand

    init(
      _ scene: DiagramScene,
      lessMotion: Bool = false,
    ) {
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
      let glide = GlideHand()
      view.glidePlayer = { moveTo, end in
        glide.take(moveTo: moveTo, end: end)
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
      self.glide = glide
      self.arrival = arrival
    }

    var looks: [ItemIdentifier: ItemLook] {
      view.drawing.looks
    }

    func look(of name: String) throws -> ItemLook? {
      try looks[ItemIdentifier(validating: name)]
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

  /// The scene of the boxes, with more added at the places given, and an arrow from `a` to each
  /// named.
  private static func scene(
    adding added: [String: Point] = [:],
    arrowsTo targets: [String] = [],
  ) throws -> DiagramScene {
    try DiagramScene(
      diagram: diagram(adding: added, arrowsTo: targets),
      measurer: CoreTextMeasurer(),
    )
  }

  /// The boxes, with more added at the places given, and an arrow from `a` to each named.
  private static func diagram(
    adding added: [String: Point] = [:],
    arrowsTo targets: [String] = [],
  ) throws -> Diagram {
    let places = boxes.merging(added) { first, _ in
      first
    }
    let arrows = try targets.map { name in
      try DiagramEdit.addConnector(DiagramConnector(
        id: ItemIdentifier(validating: "a--\(name)"),
        from: ItemIdentifier(validating: "a"),
        to: ItemIdentifier(validating: name),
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
    return try DragStage.boxes(places).applying(arrows)
  }

  private static func isClose(
    _ look: ItemLook?,
    _ opacity: Double,
    _ scale: Double,
  ) -> Bool {
    guard let look else {
      return false
    }

    return abs(look.opacity - opacity) < 0.001 && abs(look.scale - scale) < 0.001
  }

  @Test
  func `an addition out of view is held back for the whole glide, then arrives as it ends`(
  ) throws {
    let stage = try Stage(Self.scene())
    stage.view.following = .person

    try stage.view.land(
      from: Self.diagram(),
      to: Self.diagram(adding: ["new": Point(x: 1500, y: 0)]),
      number: 1,
    )
    try #require(stage.view.isGliding)
    #expect(try stage.look(of: "new")?.opacity == 0)
    stage.glide.move(to: 0.5)
    #expect(try stage.look(of: "new")?.opacity == 0)
    #expect(!stage.arrival.isHolding)

    stage.glide.end()

    #expect(stage.arrival.isHolding)
    #expect(try stage.look(of: "new")?.opacity == 0)
    stage.arrival.move(to: 0.125)
    #expect(try Self.isClose(stage.look(of: "new"), 0.68464, 0.97477))
    stage.arrival.end()
    #expect(stage.looks.isEmpty)
    stage.close()
  }

  @Test
  func `an addition already in view arrives at once, with no glide`() throws {
    let stage = try Stage(Self.scene())
    stage.view.following = .person

    try stage.view.land(
      from: Self.diagram(),
      to: Self.diagram(adding: ["new": Point(x: 500, y: 100)]),
      number: 1,
    )

    #expect(!stage.view.isGliding)
    #expect(stage.arrival.isHolding)
    #expect(try Self.isClose(stage.look(of: "new"), 0, 0.92))
    stage.arrival.move(to: 0.25)
    #expect(try Self.isClose(stage.look(of: "new"), 1, 1))
    stage.close()
  }

  @Test
  func `with less motion asked for, the view is placed at once and the box fades in at its size`(
  ) throws {
    let stage = try Stage(Self.scene(), lessMotion: true)
    stage.view.following = .person

    let added = try stage.view.land(
      from: Self.diagram(),
      to: Self.diagram(adding: ["new": Point(x: 1500, y: 0)]),
      number: 1,
    )

    stage.arrival.move(to: 0.125)

    #expect(!stage.view.isGliding)
    #expect(stage.arrival.isHolding)
    let arriving = try stage.look(of: "new")
    let look = try #require(arriving)
    #expect(look.scale == 1)
    #expect(look.opacity > 0 && look.opacity < 1)
    let box = try #require(added.shapes.first { $0.id.rawValue == "new" }).frame
    #expect(stage.view.visibleArea.maxX >= box.maxX)
    stage.close()
  }

  @Test
  func `an arrow that comes with an added box draws itself once the box is 60% in`() throws {
    let stage = try Stage(Self.scene())

    try stage.view.land(
      from: Self.diagram(),
      to: Self.diagram(adding: ["new": Point(x: 500, y: 100)], arrowsTo: ["new"]),
      number: 1,
    )
    stage.glide.end()
    stage.arrival.move(to: 0.125)
    let waiting = try stage.look(of: "a--new")
    let box = try stage.look(of: "new")
    stage.arrival.move(to: 0.3)

    #expect(Self.isClose(waiting, 0, 1))
    #expect(waiting?.drawn == 0)
    #expect(Self.isClose(box, 0.68464, 0.97477))
    #expect(try abs((stage.look(of: "a--new")?.drawn ?? 0) - 0.5) < 0.001)
    #expect(try stage.look(of: "a") == nil)
    stage.close()
  }

  @Test
  func `a second addition mid-arrival waits for the first to end, then arrives`() throws {
    let stage = try Stage(Self.scene())
    let first = try Self.diagram(adding: ["new": Point(x: 500, y: 100)])
    let second = try Self.diagram(adding: [
      "new": Point(x: 500, y: 100),
      "more": Point(x: 500, y: 300),
    ])
    try stage.view.land(from: Self.diagram(), to: first, number: 1)
    stage.glide.end()
    stage.arrival.move(to: 0.125)

    stage.view.land(from: first, to: second, number: 2)

    #expect(try Self.isClose(stage.look(of: "new"), 0.68464, 0.97477))
    #expect(!stage.view.scene.shapes.contains { $0.id.rawValue == "more" })
    stage.arrival.move(to: 0.1875)
    #expect(try Self.isClose(stage.look(of: "new"), 0.90654, 0.99252))
    stage.arrival.end()
    #expect(try stage.look(of: "new") == nil)
    #expect(try Self.isClose(stage.look(of: "more"), 0, 0.92))
    #expect(stage.view.scene.shapes.contains { $0.id.rawValue == "more" })
    stage.glide.end()
    stage.arrival.end()
    #expect(stage.looks.isEmpty)
    stage.close()
  }

  @Test
  func `a waiting addition out of view glides once the first ends, held back through the glide`(
  ) throws {
    let stage = try Stage(Self.scene())
    stage.view.following = .person
    let near = try Self.diagram(adding: ["new": Point(x: 300, y: 300)])
    let far = try Self.diagram(adding: [
      "new": Point(x: 300, y: 300),
      "far": Point(x: 1500, y: 0),
    ])
    try stage.view.land(from: Self.diagram(), to: near, number: 1)
    stage.arrival.move(to: 0.125)
    stage.view.land(from: near, to: far, number: 2)
    #expect(!stage.view.isGliding)

    stage.arrival.end()

    try #require(stage.view.isGliding)
    #expect(try stage.look(of: "far")?.opacity == 0)
    #expect(try stage.look(of: "new") == nil)
    stage.glide.end()
    #expect(stage.arrival.isHolding)
    stage.arrival.end()
    #expect(stage.looks.isEmpty)
    stage.close()
  }

  @Test
  func `a scene shown with no reveal asked, as an edit of the person's own, holds nothing`(
  ) throws {
    let stage = try Stage(Self.scene())

    stage.view.scene = try Self.scene(adding: ["new": Point(x: 500, y: 100)])

    #expect(stage.looks.isEmpty)
    #expect(!stage.arrival.isHolding)
    stage.close()
  }

  @Test
  func `another scene mid-arrival, as an undo brings, shows everything at once`() throws {
    let base = try Self.scene()
    let stage = Stage(base)
    try stage.view.land(
      from: Self.diagram(),
      to: Self.diagram(adding: ["new": Point(x: 500, y: 100)]),
      number: 1,
    )
    stage.arrival.move(to: 0.125)

    stage.view.scene = base

    #expect(stage.looks.isEmpty)
    stage.close()
  }

  @Test
  func `a glide the person stops with a pinch or a pan lets the held items arrive`() throws {
    let stage = try Stage(Self.scene())
    stage.view.following = .person
    try stage.view.land(
      from: Self.diagram(),
      to: Self.diagram(adding: ["new": Point(x: 1500, y: 0)]),
      number: 1,
    )
    try #require(stage.view.isGliding)

    stage.view.stopGliding()

    #expect(stage.arrival.isHolding)
    #expect(try stage.look(of: "new")?.opacity == 0)
    stage.close()
  }
}
