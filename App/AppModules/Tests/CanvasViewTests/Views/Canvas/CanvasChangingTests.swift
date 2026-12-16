import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// What a change from outside altered cross-fades in place, from how the canvas drew it to how
/// the change's scene draws it, and an item whose content changed rings. Played here by hand, in
/// seconds, with no clock. Ease in and out at half way is 0.5.
@MainActor
struct CanvasChangingTests {
  typealias Stage = ArrivalStage

  static func identifier(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  /// The boxes with box `a` given the title, and the colour when one is given.
  static func renaming(
    _ diagram: Diagram,
    _ name: String = "a",
    to title: String,
  ) throws -> Diagram {
    var box = try #require(diagram.shapes.first { $0.id.rawValue == name })
    box.title = title
    return try diagram.applying([.changeShape(box)])
  }

  static func progress(
    of name: String,
    in stage: Stage,
  ) throws -> Double? {
    try stage.view.drawing.changing?.progress[identifier(name)]
  }

  static func ring(
    of name: String,
    in stage: Stage,
  ) throws -> Double? {
    try stage.view.drawing.changing?.rings[identifier(name)]
  }

  @Test
  func `a renamed box cross-fades over 0.25 s and rings, then is drawn as it is`() throws {
    let stage = try Stage()
    let before = try Stage.diagram()

    let scene = try stage.view.land(
      from: before,
      to: Self.renaming(before, to: "Payments v2"),
      number: 1,
    )

    #expect(stage.view.scene == scene)
    #expect(stage.arrival.isHolding)
    #expect(stage.looks.isEmpty)
    #expect(try Self.progress(of: "a", in: stage) == 0)
    #expect(try Self.ring(of: "a", in: stage) == 0)
    #expect(try Self.progress(of: "b", in: stage) == nil)
    stage.arrival.move(to: 0.125)
    #expect(try abs((Self.progress(of: "a", in: stage) ?? 0) - 0.5) < 0.0001)
    #expect(try Self.ring(of: "a", in: stage) == 1)
    stage.arrival.move(to: 0.8)
    #expect(try Self.progress(of: "a", in: stage) == 1)
    #expect(try Self.ring(of: "a", in: stage) == 0)
    stage.arrival.end()
    #expect(stage.view.drawing.changing == nil)
    #expect(!stage.arrival.isHolding)
    stage.close()
  }

  @Test(arguments: [0.0625, 0.125, 0.1875])
  func `a renamed box never dims on screen where it is covered before and after`(
    seconds: Double,
  ) throws {
    let stage = try Stage()
    stage.view.appearance = NSAppearance(named: .aqua)
    let before = try Stage.diagram()
    let scene = try stage.view.land(
      from: before,
      to: Self.renaming(before, to: "Payments v2"),
      number: 1,
    )
    let box = try #require(scene.shapes.first { $0.id.rawValue == "a" }).frame
    let onView = stage.view.convert(
      CanvasArea.viewRect(of: box, in: scene),
      from: stage.view.drawing,
    )
    stage.arrival.move(to: seconds)
    let mid = try Self.picture(of: stage.view)

    stage.arrival.end()
    let end = try Self.picture(of: stage.view)

    let edge = CGRect(x: onView.minX + 3, y: onView.minY + 3, width: 8, height: onView.height - 6)
    #expect(try Self.differingPixels(mid, end, in: edge, of: stage.view) == 0)
    #expect(try Self
      .differingPixels(mid, end, in: onView.insetBy(dx: 12, dy: 8), of: stage.view) > 0)
    stage.close()
  }

  @Test
  func `a scene of the person's own mid-change shows everything at once and lets go`() throws {
    let stage = try Stage()
    let before = try Stage.diagram()
    let after = try Self.renaming(before, to: "Payments v2")
    stage.view.land(from: before, to: after, number: 1)
    stage.arrival.move(to: 0.1)
    try stage.view.land(from: after, to: Self.renaming(after, "b", to: "Later"), number: 2)

    stage.view.scene = try DiagramScene(diagram: after, measurer: CoreTextMeasurer())
      .selecting([Self.identifier("a")])

    #expect(stage.view.drawing.changing == nil)
    #expect(stage.view.motions.isEmpty)
    stage.arrival.end()
    #expect(stage.view.drawing.changing == nil)
    #expect(!stage.arrival.isHolding)
    stage.close()
  }

  @Test
  func `a box renamed again while it changes cross-fades twice, each from what is drawn`() throws {
    let stage = try Stage()
    let before = try Stage.diagram()
    let first = try Self.renaming(before, to: "Payments v2")
    let second = try Self.renaming(first, to: "Payments v3")
    stage.view.land(from: before, to: first, number: 1)
    stage.arrival.move(to: 0.125)

    stage.view.land(from: first, to: second, number: 2)

    #expect(try abs((Self.progress(of: "a", in: stage) ?? 0) - 0.5) < 0.0001)
    stage.arrival.end()
    #expect(stage.arrival.isHolding)
    #expect(try Self.progress(of: "a", in: stage) == 0)
    let drawn = try #require(stage.view.drawing.changing?.before.shapes.first {
      $0.id.rawValue == "a"
    })
    #expect(drawn.texts.map(\.text).joined().contains("v2"))
    stage.arrival.move(to: 0.125)
    #expect(try abs((Self.progress(of: "a", in: stage) ?? 0) - 0.5) < 0.0001)
    stage.arrival.end()
    #expect(stage.view.drawing.changing == nil)
    stage.close()
  }

  @Test
  func `with less motion, a renamed box still cross-fades in place and rings`() throws {
    let stage = try Stage(lessMotion: true)
    let before = try Stage.diagram()

    try stage.view.land(from: before, to: Self.renaming(before, to: "Payments v2"), number: 1)
    stage.arrival.move(to: 0.125)

    let changing = try #require(stage.view.drawing.changing)
    #expect(stage.arrival.isHolding)
    #expect(changing.progress.values.allSatisfy { progress in
      abs(progress - 0.5) < 0.001
    })
    #expect(changing.rings.values.allSatisfy { ring in
      ring == 1
    })
    #expect(!changing.rings.isEmpty)
    stage.close()
  }

  @Test
  func `a card whose source changed keeps its old picture to fade from`() throws {
    let base = try Stage.diagram()
    var figure = try DiagramFigure(
      id: Self.identifier("fig"),
      title: "",
      notation: FigureNotation(validating: "mermaid"),
      source: "graph TD; a --> b",
      position: DiagramPosition(point: Point(x: 450, y: 100), isPlacedByPerson: true),
      size: Size(width: 200, height: 120),
    )
    let shown = try base.applying([.addFigure(figure)])
    let stage = try Stage(shown)
    let picture = try FigurePicture.drawn(FigurePDFPage.solid(width: 80, height: 80))
    stage.view.drawing.pictures = [figure.id: picture]
    figure.source = "graph TD; a --> c"

    try stage.view.land(from: shown, to: shown.applying([.changeFigure(figure)]), number: 1)
    stage.view.drawing.pictures = [figure.id: .pending]

    #expect(stage.view.drawing.changing?.pictures[figure.id] == picture)
    #expect(stage.view.drawing.changing?.progress[figure.id] == 0)
    #expect(stage.view.drawing.changing?.rings[figure.id] == 0)
    stage.close()
  }

  /// Changes that leave box `a`, filled red, drawn past the new drawing's edge as it was: one
  /// that shrinks it at the right edge, and one that moves it off the top-left corner, where the
  /// area's origin moves; with a strip inside the old box, by the box's frame.
  nonisolated static let edges: [(String, @Sendable (Rect) -> Rect)] = [
    ("shrunk at the right edge", { box in
      Rect(x: box.maxX - 20, y: box.minY + 5, width: 15, height: box.size.height - 10)
    }),
    ("moved off the top-left corner", { box in
      Rect(x: box.minX + 5, y: box.minY + 5, width: 15, height: box.size.height - 10)
    }),
  ]

  /// The boxes for an edge case, `a` filled red, and the change to them.
  private static func edgeCase(_ name: String) throws -> (Diagram, Diagram) {
    let places: [String: Point] = name == "shrunk at the right edge"
      ? ["a": Point(x: 300, y: 0), "b": Point(x: 0, y: 0), "c": Point(x: 0, y: 200)]
      : ["a": Point(x: 0, y: 0), "b": Point(x: 300, y: 100), "c": Point(x: 100, y: 250)]
    var shown = try DragStage.boxes(places)
    var box = try #require(shown.shapes.first { $0.id.rawValue == "a" })
    box.fill = DiagramColor(red: 1, green: 0, blue: 0, opacity: 1)
    shown = try shown.applying([.changeShape(box)])
    let edit: DiagramEdit = try name == "shrunk at the right edge"
      ? .resize(identifier("a"), to: Size(width: 40, height: 40))
      : .move(
        identifier("a"),
        to: DiagramPosition(point: Point(x: 150, y: 150), isPlacedByPerson: true),
      )
    return try (shown, shown.applying([edit]))
  }

  @Test(arguments: edges)
  func `an altered box past the new drawing's edge is drawn whole, where it was`(
    edge: (String, @Sendable (Rect) -> Rect),
  ) throws {
    let (shown, after) = try Self.edgeCase(edge.0)
    let stage = try Stage(shown)
    stage.view.following = .person
    stage.view.appearance = NSAppearance(named: .aqua)
    let before = DiagramScene(diagram: shown, measurer: CoreTextMeasurer())
    let box = try #require(before.shapes.first { $0.id.rawValue == "a" }).frame
    let strip = edge.1(box)
    let onView = stage.view.convert(
      CanvasArea.viewRect(of: strip, in: before),
      from: stage.view.drawing,
    )
    let drawn = try Self.picture(of: stage.view)

    let scene = stage.view.land(from: shown, to: after, number: 1)
    let held = try Self.picture(of: stage.view)

    let place = stage.view.convert(
      CanvasArea.viewRect(of: strip, in: scene),
      from: stage.view.drawing,
    )
    #expect(place == onView)
    #expect(!stage.view.convert(stage.view.drawing.bounds, from: stage.view.drawing)
      .intersects(onView))
    #expect(try Self.differingPixels(drawn, held, in: onView, of: stage.view) == 0)
    stage.arrival.end()
    let ended = try Self.picture(of: stage.view)
    #expect(try Self.differingPixels(drawn, ended, in: onView, of: stage.view) > 0)
    stage.close()
  }

  /// What the view shows, drawn into a bitmap.
  static func picture(of view: NSView) throws -> NSBitmapImageRep {
    let picture = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
    view.cacheDisplay(in: view.bounds, to: picture)
    return picture
  }

  /// How many pixels of the two pictures of the view differ within the rectangle, in the view's
  /// own units, by more than one level in 255 in any component.
  static func differingPixels(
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
        let apart = [
          one.redComponent - other.redComponent,
          one.greenComponent - other.greenComponent,
          one.blueComponent - other.blueComponent,
        ].map(abs).max() ?? 0
        if apart > 1.5 / 255 {
          count += 1
        }
      }
    }
    return count
  }
}
