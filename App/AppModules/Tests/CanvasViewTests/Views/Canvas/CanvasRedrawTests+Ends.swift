import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A redraw's pictures sit on the screen's own pixel grid, so its first frame is what painting
/// the scene before live shows and its last is what painting the scene after live shows, each
/// pixel to within a level but for at most four glyph-edge pixels within 12, at any zoom, on a
/// 1x or a 2x screen, with the drawing's area and the scroll starting off whole points.
extension CanvasRedrawTests {
  /// How the canvas is shown: its zoom, the screen's pixels per point, and whether the drawing's
  /// area and the scroll start off whole points.
  struct Shown: Sendable, CustomTestStringConvertible {
    let zoom: Double
    let backing: Double
    let isFractional: Bool

    var testDescription: String {
      "zoom \(zoom), \(Int(backing))x\(isFractional ? ", off whole points" : "")"
    }
  }

  nonisolated static let shownWays = [1.0, 1.25, 1.5, 0.67, 2].flatMap { zoom in
    [1.0, 2].flatMap { backing in
      [false, true].map { isFractional in
        Shown(zoom: zoom, backing: backing, isFractional: isFractional)
      }
    }
  }

  @Test(arguments: shownWays)
  func `a redraw's first and last frames are live paintings of its scenes, to a level`(
    shown: Shown,
  ) throws {
    let odd = shown.isFractional ? ["odd": Point(x: -13.37, y: -7.21)] : [:]
    let before = try RedrawStage.diagram(
      adding: RedrawStage.grid("x").merging(odd) { one, _ in one },
    )
    let stage = try Stage(before, backingScale: shown.backing)
    stage.view.following = .person
    stage.view.magnification = shown.zoom
    if shown.isFractional {
      let corner = stage.view.contentView.bounds.origin
      stage.view.contentView.scroll(to: NSPoint(x: corner.x + 0.37, y: corner.y + 0.61))
      try #require(CanvasArea.rect(around: stage.view.scene).minX.rounded() != CanvasArea
        .rect(around: stage.view.scene).minX)
    }
    let live = try RedrawStage.picture(of: stage)
    try #require(Double(live.pixelsWide) == stage.view.bounds.width * shown.backing)

    let renamed = try RedrawStage.renamed(before)
    stage.view.land(from: before, to: renamed, number: 1)
    try #require(!stage.view.isGliding)
    try #require(stage.view.drawing.redraw.pictures != nil)
    stage.arrival.move(to: 0)
    let first = try RedrawStage.picture(of: stage)
    stage.arrival.move(to: 1.0 / 120)
    let next = try RedrawStage.picture(of: stage)
    stage.arrival.move(to: CanvasMotion.redrawingTime - 1.0 / 120)
    let last = try RedrawStage.picture(of: stage)
    stage.arrival.end()
    let after = try RedrawStage.picture(of: stage)

    // A glyph placed at a zoom such as 0.67, which no binary number holds exactly, can land a
    // hair's breadth either side of where the picture puts it: at most four edge pixels, by at
    // most 12 levels (9 seen, at 0.67 on a 2x screen).
    for (frame, scene) in [(first, live), (next, live), (last, after)] {
      let largest = try RedrawStage.largestDifference(frame, scene)
      #expect(try RedrawStage.differing(frame, scene, of: stage) <= 4, "by up to \(largest)")
      #expect(try RedrawStage.differing(frame, scene, by: 12, of: stage) == 0, "by \(largest)")
    }
    #expect(try RedrawStage.differing(live, after, of: stage) > 0)
    stage.close()
  }
}
