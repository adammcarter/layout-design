import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A change too large to play in its beats is redrawn: held, the canvas shows the scene before as
/// painting it live does; playing, it fades between two pictures made once, of the part of the
/// canvas the window shows, at the screen's pixels, added together so nothing both cover lets
/// the canvas through; from its end it shows the scene after as painting it live does. A scroll,
/// a zoom or a change of appearance ends it at once, and its pictures go when it ends.
@MainActor
struct CanvasRedrawTests {
  typealias Stage = ArrivalStage

  @Test
  func `a redraw shows the scene before at its start and the scene after from its end`() throws {
    let before = try RedrawStage.diagram()
    let after = try RedrawStage.renamed(before)
    let stage = try Stage(before)
    let old = try RedrawStage.picture(of: RedrawStage.plain(before))
    let new = try RedrawStage.picture(of: RedrawStage.plain(after))

    stage.view.land(from: before, to: after, number: 1)

    try #require(stage.arrival.isHolding)
    try #require(!stage.view.isGliding)
    #expect(try RedrawStage.differing(RedrawStage.picture(of: stage), old, of: stage) == 0)
    stage.arrival.move(to: 0.35)
    #expect(try RedrawStage.differing(RedrawStage.picture(of: stage), new, of: stage) == 0)
    stage.arrival.end()
    #expect(try RedrawStage.differing(RedrawStage.picture(of: stage), new, of: stage) == 0)
    stage.close()
  }

  /// Moments a quarter, half and three quarters of the way through a redraw.
  nonisolated static let partWay = [0.0875, 0.175, 0.2625]

  @Test(arguments: partWay)
  func `part way through a redraw an item both scenes draw the same is unchanged`(
    seconds: Double,
  ) throws {
    let before = try RedrawStage.diagram()
    let after = try RedrawStage.renamed(before)
    let stage = try Stage(before)
    let new = try RedrawStage.picture(of: RedrawStage.plain(after))
    stage.view.land(from: before, to: after, number: 1)

    stage.arrival.move(to: seconds)

    let mid = try RedrawStage.picture(of: stage)
    let kept = try RedrawStage.onCanvas("a", in: stage.view.scene, of: stage).insetBy(
      dx: -3,
      dy: -3,
    )
    #expect(try RedrawStage.differing(mid, new, in: kept, of: stage) == 0)
    let renamed = try RedrawStage.onCanvas("x0", in: stage.view.scene, of: stage)
    #expect(try RedrawStage.differing(mid, new, in: renamed, of: stage) > 0)
    stage.close()
  }

  @Test(arguments: partWay)
  func `part way, boxes taking removed boxes' places never let the canvas through`(
    seconds: Double,
  ) throws {
    let red = Set(RedrawStage.grid("x").keys).union(RedrawStage.grid("y").keys)
    let before = try RedrawStage.diagram(red: red)
    let after = try RedrawStage.diagram(adding: RedrawStage.grid("y"), red: red)
    let stage = try Stage(before)
    let new = try RedrawStage.picture(of: RedrawStage.plain(after))
    stage.view.land(from: before, to: after, number: 1)
    try #require(!stage.view.isGliding)

    stage.arrival.move(to: seconds)

    let mid = try RedrawStage.picture(of: stage)
    for name in RedrawStage.grid("y").keys {
      let box = try RedrawStage.onCanvas(name, in: stage.view.scene, of: stage)
      // Clear of the rounded corners and the centred name.
      let fill = CGRect(x: box.minX + 6, y: box.midY - 4, width: 12, height: 8)
      #expect(try RedrawStage.differing(mid, new, in: fill, of: stage) == 0, "\(name)")
    }
    stage.close()
  }

  @Test(arguments: partWay)
  func `part way, a box only the scene before draws is as far to the canvas colour`(
    seconds: Double,
  ) throws {
    let gone = ["gone": Point(x: 450, y: 100)]
    let before = try RedrawStage.diagram(
      adding: RedrawStage.grid("x").merging(gone) { one, _ in one },
      red: ["gone"],
    )
    let after = try RedrawStage.renamed(RedrawStage.diagram())
    let stage = try Stage(before)
    let old = try RedrawStage.picture(of: RedrawStage.plain(before))
    stage.view.land(from: before, to: after, number: 1)
    try #require(!stage.view.isGliding)
    let box = try RedrawStage.onCanvas(
      "gone",
      in: DiagramScene(diagram: before, measurer: CoreTextMeasurer()),
      of: stage,
    )
    let fill = CGRect(x: box.minX + 6, y: box.midY - 4, width: 12, height: 8)
    let canvas = try RedrawStage.pixel(old, x: 2, y: 2)
    let progress = try #require(stage.view.arrival?.motion.redrawProgress(at: seconds))
    try #require(progress > 0.05 && progress < 0.95)

    stage.arrival.move(to: seconds)

    let mid = try RedrawStage.picture(of: stage)
    let pixels = RedrawStage.pixelRect(fill, of: stage, in: mid)
    for y in Int(pixels.minY) ..< Int(pixels.maxY) {
      for x in Int(pixels.minX) ..< Int(pixels.maxX) {
        let red = try RedrawStage.pixel(old, x: x, y: y)
        let shown = try RedrawStage.pixel(mid, x: x, y: y)
        for channel in 0 ..< 3 {
          let blend = Double(red[channel]) * (1 - progress) + Double(canvas[channel]) * progress
          #expect(abs(Double(shown[channel]) - blend) <= 2, "\(x), \(y): \(shown) from \(red)")
        }
      }
    }
    stage.close()
  }

  @Test
  func `a leaving box past the new drawing's edge is whole a quarter of the way`() throws {
    let far = ["far": Point(x: 600, y: 100)]
    let before = try RedrawStage.diagram(
      adding: RedrawStage.grid("x").merging(far) { one, _ in one },
      red: ["far"],
    )
    let after = try RedrawStage.renamed(RedrawStage.diagram())
    let maker = CountingPictureMaker()
    let stage = try Stage(before)
    stage.view.redrawPictureMaker = maker
    stage.view.land(from: before, to: after, number: 1)
    try #require(stage.view.isGliding)
    #expect(maker.scales.isEmpty)
    stage.glide.end()
    #expect(maker.scales.count == 2)
    let area = CanvasArea.rect(around: stage.view.scene)

    stage.arrival.move(to: 0.12)

    let picture = try RedrawStage.picture(of: stage)
    let scene = DiagramScene(diagram: before, measurer: CoreTextMeasurer())
    let drawn = try RedrawStage.onCanvas("far", in: scene, of: stage)
    // A strip of its fill clear of the rounded corners and the centred name.
    let strip = CGRect(x: drawn.maxX - 25, y: drawn.midY - 5, width: 19, height: 10)
      .intersection(stage.view.bounds)
    let pastEdge = stage.view.drawing.convert(
      CGRect(x: area.width, y: 0, width: 400, height: area.height),
      to: stage.view,
    )
    try #require(strip.intersection(pastEdge).width > 10, "\(strip) past \(pastEdge)")
    let pixels = RedrawStage.pixelRect(strip, of: stage, in: picture)
    var pale = 0
    for y in Int(pixels.minY) ..< Int(pixels.maxY) {
      for x in Int(pixels.minX) ..< Int(pixels.maxX) {
        let rgba = try RedrawStage.pixel(picture, x: x, y: y)
        if rgba[0] - rgba[1] < 100 {
          pale += 1
        }
      }
    }
    #expect(pale == 0)
    stage.close()
  }
}
