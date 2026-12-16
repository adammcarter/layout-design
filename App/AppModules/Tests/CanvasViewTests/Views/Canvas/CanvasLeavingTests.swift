import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// What a change from outside removed leaves, painted from the scene the canvas drew before:
/// its arrows pull back into their start, then its boxes, notes and cards shrink as they fade,
/// then what it added arrives. Played here by hand, in seconds, with no clock. The eased values
/// are Core Animation's ease-in (`TimingCurveTests`): at half way 0.68464 is left.
@MainActor
struct CanvasLeavingTests {
  typealias Stage = ArrivalStage

  static func identifier(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  /// The boxes, with arrows `a--c` and `b--c`, a note `note-c` pinned to `c`, and more boxes
  /// added at the places given.
  static func diagram(adding added: [String: Point] = [:]) throws -> Diagram {
    let arrows = try ["a", "b"].map { start in
      try DiagramEdit.addConnector(DiagramConnector(
        id: identifier("\(start)--c"),
        from: identifier(start),
        to: identifier("c"),
        label: start == "a" ? "calls" : "",
        subtitle: "",
        line: DiagramStroke(color: nil, width: 1, pattern: .solid),
        startHead: nil,
        endHead: .filled,
        badge: nil,
        isCrossedOut: false,
        presetName: nil,
      ))
    }
    let note = try DiagramEdit.addNote(DiagramNote(
      id: identifier("note-c"),
      text: "Pinned",
      pinnedTo: identifier("c"),
      position: DiagramPosition(point: Point(x: 150, y: 260), isPlacedByPerson: true),
    ))
    return try Stage.diagram(adding: added).applying(arrows + [note])
  }

  /// The diagram with the named items removed, each with what cannot stand without it.
  static func diagram(
    removing names: [String],
    adding added: [String: Point] = [:],
  ) throws -> Diagram {
    try diagram(adding: added).applying(names.map { name in
      try DiagramEdit.remove(identifier(name))
    })
  }

  static func isPulledBack(
    _ look: ItemLook?,
    leaving left: Double,
  ) -> Bool {
    guard let look else {
      return false
    }

    return abs(look.drawn - left) < 0.001 && abs(look.opacity - left) < 0.001
  }

  static func isShrinking(
    _ look: ItemLook?,
    leaving left: Double,
  ) -> Bool {
    guard let look else {
      return false
    }

    return abs(look.opacity - left) < 0.001 && abs(look.scale - (0.92 + 0.08 * left)) < 0.001
  }

  @Test
  func `a removed box's arrows pull back, then it and its pinned note shrink as they fade`(
  ) throws {
    let stage = try Stage(Self.diagram())

    try stage.view.land(from: Self.diagram(), to: Self.diagram(removing: ["c"]), number: 1)
    stage.glide.end()

    #expect(!stage.draws("c"))
    #expect(Set(stage.leavingLooks.keys.map(\.rawValue)) == ["c", "a--c", "b--c", "note-c"])
    #expect(stage.arrival.isHolding)
    #expect(!stage.view.drawing.leaving.isHidden)
    for name in ["a--c", "b--c"] {
      #expect(try Self.isPulledBack(stage.leavingLook(of: name), leaving: 1), "\(name)")
    }
    stage.arrival.move(to: 0.075)
    for name in ["a--c", "b--c"] {
      #expect(try Self.isPulledBack(stage.leavingLook(of: name), leaving: 0.68464), "\(name)")
    }
    #expect(try Self.isShrinking(stage.leavingLook(of: "c"), leaving: 1))
    stage.arrival.move(to: 0.15)
    #expect(try Self.isPulledBack(stage.leavingLook(of: "a--c"), leaving: 0))
    stage.arrival.move(to: 0.25)
    #expect(try Self.isShrinking(stage.leavingLook(of: "c"), leaving: 0.68464))
    #expect(try Self.isShrinking(stage.leavingLook(of: "note-c"), leaving: 0.68464))
    stage.arrival.end()
    #expect(stage.leavingLooks.isEmpty)
    #expect(stage.view.drawing.leaving.isHidden)
    #expect(!stage.arrival.isHolding)
    stage.close()
  }

  @Test
  func `an arrow removed by itself pulls back over 0.15 s`() throws {
    let stage = try Stage(Self.diagram())

    try stage.view.land(from: Self.diagram(), to: Self.diagram(removing: ["b--c"]), number: 1)

    #expect(Set(stage.leavingLooks.keys.map(\.rawValue)) == ["b--c"])
    stage.arrival.move(to: 0.075)
    #expect(try Self.isPulledBack(stage.leavingLook(of: "b--c"), leaving: 0.68464))
    stage.arrival.move(to: 0.15)
    #expect(try Self.isPulledBack(stage.leavingLook(of: "b--c"), leaving: 0))
    stage.arrival.end()
    #expect(stage.leavingLooks.isEmpty)
    stage.close()
  }

  @Test
  func `what a change added arrives while what it removed leaves`() throws {
    let stage = try Stage(Self.diagram())
    let after = try Self.diagram(removing: ["c"], adding: ["new": Point(x: 500, y: 100)])

    try stage.view.land(from: Self.diagram(), to: after, number: 1)

    try #require(stage.view.isGliding)
    stage.glide.end()
    stage.arrival.move(to: 0.125)
    #expect(try abs((stage.look(of: "new")?.opacity ?? 0) - 0.68464) < 0.001)
    #expect(try Self.isShrinking(stage.leavingLook(of: "c"), leaving: 1))
    stage.arrival.move(to: 0.25)
    #expect(try stage.look(of: "new")?.opacity == 1)
    #expect(try Self.isShrinking(stage.leavingLook(of: "c"), leaving: 0.68464))
    stage.arrival.move(to: 0.35)
    #expect(try Self.isShrinking(stage.leavingLook(of: "c"), leaving: 0))
    stage.arrival.end()
    #expect(stage.looks.isEmpty)
    #expect(stage.leavingLooks.isEmpty)
    stage.close()
  }

  @Test
  func `with less motion, what a change removed fades out at its own size`() throws {
    let stage = try Stage(Self.diagram(), lessMotion: true)

    try stage.view.land(from: Self.diagram(), to: Self.diagram(removing: ["c"]), number: 1)
    stage.arrival.move(to: 0.25)

    #expect(!stage.draws("c"))
    let leaving = try stage.leavingLook(of: "c")
    let look = try #require(leaving)
    #expect(look.scale == 1)
    #expect(look.opacity > 0 && look.opacity < 1)
    #expect(!stage.view.drawing.leaving.isHidden)
    #expect(stage.arrival.isHolding)
    stage.close()
  }

  @Test
  func `a scene of the person's own mid-motion shows everything at once and lets go`() throws {
    let stage = try Stage(Self.diagram())
    let after = try Self.diagram(removing: ["c"])
    try stage.view.land(from: Self.diagram(), to: after, number: 1)
    stage.arrival.move(to: 0.1)

    stage.view.scene = try DiagramScene(diagram: after, measurer: CoreTextMeasurer())
      .selecting([Self.identifier("a")])

    #expect(stage.leavingLooks.isEmpty)
    #expect(stage.view.drawing.leaving.isHidden)
    #expect(stage.view.motions.isEmpty)
    stage.close()
  }

  @Test
  func `a scene of the person's own mid-removal drops the change waiting too`() throws {
    let stage = try Stage(Self.diagram())
    let after = try Self.diagram(removing: ["c"])
    try stage.view.land(from: Self.diagram(), to: after, number: 1)
    stage.arrival.move(to: 0.1)
    try stage.view.land(from: after, to: after.applying([.remove(Self.identifier("b"))]), number: 2)
    try #require(stage.view.motions.waiting != nil)

    stage.view.scene = try DiagramScene(diagram: after, measurer: CoreTextMeasurer())
      .selecting([Self.identifier("a")])

    #expect(stage.view.motions.isEmpty)
    #expect(stage.view.motions.waiting == nil)
    #expect(stage.leavingLooks.isEmpty)
    stage.arrival.end()
    #expect(stage.draws("b"))
    #expect(stage.leavingLooks.isEmpty)
    #expect(!stage.arrival.isHolding)
    stage.close()
  }

  @Test
  func `a removal landing mid-arrival waits, then leaves from what is drawn`() throws {
    let stage = try Stage(Self.diagram())
    let added = try Self.diagram(adding: ["new": Point(x: 500, y: 100)])
    try stage.view.land(from: Self.diagram(), to: added, number: 1)
    stage.glide.end()
    stage.arrival.move(to: 0.125)

    let removed = try added.applying([.remove(Self.identifier("c"))])
    stage.view.land(from: added, to: removed, number: 2)

    #expect(stage.draws("c"))
    #expect(stage.leavingLooks.isEmpty)
    stage.arrival.end()
    #expect(!stage.draws("c"))
    #expect(try Self.isShrinking(stage.leavingLook(of: "c"), leaving: 1))
    #expect(try stage.look(of: "new") == nil)
    stage.glide.end()
    stage.arrival.end()
    #expect(stage.leavingLooks.isEmpty)
    stage.close()
  }

  @Test
  func `the glide to what was added out of view comes first, with what leaves shown whole`(
  ) throws {
    let stage = try Stage(Self.diagram())
    stage.view.following = .person
    let after = try Self.diagram(removing: ["c"], adding: ["far": Point(x: 1500, y: 0)])

    try stage.view.land(from: Self.diagram(), to: after, number: 1)

    try #require(stage.view.isGliding)
    #expect(try stage.leavingLook(of: "c") == ItemLook(opacity: 1, scale: 1))
    #expect(try stage.leavingLook(of: "a--c") == ItemLook(opacity: 1, scale: 1))
    #expect(try stage.look(of: "far")?.opacity == 0)
    stage.glide.move(to: 0.5)
    #expect(try stage.leavingLook(of: "c") == ItemLook(opacity: 1, scale: 1))
    #expect(!stage.arrival.isHolding)
    stage.glide.end()
    #expect(stage.arrival.isHolding)
    #expect(try stage.leavingLook(of: "c") == ItemLook(opacity: 1, scale: 1))
    stage.arrival.end()
    #expect(stage.leavingLooks.isEmpty)
    stage.close()
  }

  /// Removals at the drawing's edges, by what they remove, with a box they remove that lies
  /// outside the scene after's area: past its bottom, and past its top-left corner, where the
  /// area's origin moves.
  nonisolated static let edges: [([String], String)] = [(["c"], "c"), (["a", "c"], "a")]

  @Test(arguments: edges)
  func `a removed box past the new drawing's edge is drawn whole, and the drawing keeps its size`(
    names: [String],
    name: String,
  ) throws {
    let stage = try Stage(Self.diagram())
    stage.view.following = .person
    let before = try DiagramScene(diagram: Self.diagram(), measurer: CoreTextMeasurer())
    let box = try #require(before.shapes.first { $0.id.rawValue == name }).frame

    let scene = try stage.view.land(
      from: Self.diagram(),
      to: Self.diagram(removing: names),
      number: 1,
    )
    stage.arrival.move(to: 0.2)

    let drawing = stage.view.drawing
    let leaving = drawing.leaving
    let area = CanvasArea.rect(around: scene)
    #expect(drawing.frame.size == area.size)
    #expect(leaving.superview === drawing)
    #expect(!drawing.clipsToBounds)
    #expect(leaving.frame.contains(CanvasArea.viewRect(of: box, in: scene)))
    #expect(!drawing.bounds.contains(CanvasArea.viewRect(of: box, in: scene)))
    stage.close()
  }

  @Test(arguments: edges)
  func `a removed box past the new drawing's edge reaches the screen whole, where it was`(
    edge: ([String], String),
  ) throws {
    let stage = try Stage(Self.diagram())
    stage.view.following = .person
    stage.view.appearance = NSAppearance(named: .aqua)
    let before = try DiagramScene(diagram: Self.diagram(), measurer: CoreTextMeasurer())
    let box = try #require(before.shapes.first { $0.id.rawValue == edge.1 }).frame
    let kept = try #require(before.shapes.first { $0.id.rawValue == "b" }).frame
    let place = { (frame: Rect, scene: DiagramScene) in
      stage.view.convert(CanvasArea.viewRect(of: frame, in: scene), from: stage.view.drawing)
    }
    let onView = place(box, before)
    let keptOnView = place(kept, before)
    let drawn = try Self.picture(of: stage.view)

    let scene = try stage.view.land(
      from: Self.diagram(),
      to: Self.diagram(removing: edge.0),
      number: 1,
    )
    let leaving = try Self.picture(of: stage.view)

    #expect(place(box, scene) == onView)
    #expect(place(kept, scene) == keptOnView)
    #expect(!stage.view.convert(stage.view.drawing.bounds, from: stage.view.drawing)
      .intersects(onView))
    #expect(try Self.differingPixels(drawn, leaving, in: onView, of: stage.view) == 0)
    stage.view.drawing.leaving.looks = [:]
    let gone = try Self.picture(of: stage.view)
    #expect(try Self.differingPixels(drawn, gone, in: onView, of: stage.view) > 0)
    stage.close()
  }

  /// What the view shows, drawn into a bitmap.
  private static func picture(of view: NSView) throws -> NSBitmapImageRep {
    let picture = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
    view.cacheDisplay(in: view.bounds, to: picture)
    return picture
  }

  /// How many pixels of the two pictures of the view differ within the rectangle, in the view's
  /// own units.
  private static func differingPixels(
    _ first: NSBitmapImageRep,
    _ second: NSBitmapImageRep,
    in rect: CGRect,
    of view: NSView,
  ) throws -> Int {
    let scale = Double(first.pixelsWide) / view.bounds.width
    let columns = Int(rect.minX * scale) ..< Int(rect.maxX * scale)
    let top = view.isFlipped ? rect.minY : view.bounds.height - rect.maxY
    let rows = Int(top * scale) ..< Int((top + rect.height) * scale)
    var count = 0
    for x in columns {
      for y in rows {
        let one = try #require(first.colorAt(x: x, y: y)?.usingColorSpace(.sRGB))
        let other = try #require(second.colorAt(x: x, y: y)?.usingColorSpace(.sRGB))
        if abs(one.redComponent - other.redComponent) > 0.05
          || abs(one.blueComponent - other.blueComponent) > 0.05
        {
          count += 1
        }
      }
    }
    return count
  }
}
