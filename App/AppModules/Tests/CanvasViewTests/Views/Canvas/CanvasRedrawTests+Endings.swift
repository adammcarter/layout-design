import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A redraw asks for its two pictures once, at the pixels the screen shows, and lets them go when
/// it ends, at its end or at once when what the window shows changes under it.
extension CanvasRedrawTests {
  @Test(arguments: [1, 5, 30])
  func `a redraw asks for its two pictures once, however many frames it plays`(
    frames: Int,
  ) throws {
    let before = try RedrawStage.diagram()
    let maker = CountingPictureMaker()
    let stage = try Stage(before)
    stage.view.redrawPictureMaker = maker
    try stage.view.land(from: before, to: RedrawStage.renamed(before), number: 1)

    for frame in 1 ... frames {
      stage.arrival.move(to: 0.35 * Double(frame) / Double(frames))
    }
    stage.arrival.end()

    #expect(maker.scales.count == 2)
    stage.close()
  }

  @Test(arguments: [1.0, 1.5])
  func `a redraw's pictures have the pixels the screen shows the canvas at`(
    zoom: Double,
  ) throws {
    let before = try RedrawStage.diagram()
    let maker = CountingPictureMaker()
    let stage = try Stage(before)
    stage.view.redrawPictureMaker = maker
    stage.view.magnification = zoom
    let pixels = Double(stage.window.backingScaleFactor) * zoom

    try stage.view.land(from: before, to: RedrawStage.renamed(before), number: 1)
    stage.glide.end()

    #expect(maker.scales.count == 2)
    for scale in maker.scales {
      #expect(abs(scale - pixels) < 0.000001, "\(scale)")
    }
    stage.close()
  }

  /// Ways what the window shows can change under a redraw playing.
  nonisolated static let moves: [(String, @MainActor (Stage) -> Void)] = [
    ("a scroll", { stage in
      let shown = stage.view.contentView.bounds.origin
      stage.view.contentView.scroll(to: NSPoint(x: shown.x + 20, y: shown.y + 10))
    }),
    ("a zoom", { stage in
      stage.view.magnification = 1.25
    }),
    ("a resize", { stage in
      stage.view.setFrameSize(NSSize(width: 700, height: 500))
    }),
    ("a change of appearance", { stage in
      stage.view.drawing.redraw.viewDidChangeEffectiveAppearance()
    }),
    ("a change of the screen's pixels", { stage in
      stage.view.drawing.redraw.viewDidChangeBackingProperties()
    }),
  ]

  @Test(arguments: moves)
  func `a change to what the window shows ends a redraw at once, its pictures let go`(
    name: String,
    move: @MainActor (Stage) -> Void,
  ) throws {
    let before = try RedrawStage.diagram()
    let stage = try Stage(before)
    try stage.view.land(from: before, to: RedrawStage.renamed(before), number: 1)
    stage.arrival.move(to: 0.1)
    weak let pictures = stage.view.drawing.redraw.pictures
    try #require(pictures != nil)

    move(stage)

    #expect(stage.view.arrival == nil, "\(name)")
    #expect(stage.view.drawing.redraw.isHidden, "\(name)")
    #expect(stage.view.drawing.redraw.before == nil, "\(name)")
    #expect(pictures == nil, "\(name)")
    stage.close()
  }

  @Test
  func `a redraw lets go of its pictures when it ends`() throws {
    let before = try RedrawStage.diagram()
    let stage = try Stage(before)
    try stage.view.land(from: before, to: RedrawStage.renamed(before), number: 1)
    stage.arrival.move(to: 0.2)
    weak let pictures = stage.view.drawing.redraw.pictures
    try #require(pictures != nil)

    stage.arrival.end()

    #expect(pictures == nil)
    #expect(stage.view.drawing.redraw.isHidden)
    stage.close()
  }

  @Test
  func `with less motion a redraw still fades once between its two pictures`() throws {
    let before = try RedrawStage.diagram()
    let after = try RedrawStage.renamed(before)
    let maker = CountingPictureMaker()
    let stage = try Stage(before, lessMotion: true)
    stage.view.redrawPictureMaker = maker

    stage.view.land(from: before, to: after, number: 1)
    stage.arrival.move(to: 0.175)

    #expect(!stage.view.isGliding)
    #expect(maker.scales.count == 2)
    #expect(stage.view.arrival != nil)
    #expect(!stage.view.drawing.redraw.isHidden)
    #expect(abs(stage.view.drawing.redraw.progress - 0.5) < 0.001)
    stage.close()
  }

  @Test
  func `a click during a redraw reaches the canvas, and the scene it brings ends the redraw`(
  ) throws {
    let before = try RedrawStage.diagram()
    let stage = try Stage(before)
    let after = try RedrawStage.renamed(before)
    stage.view.land(from: before, to: after, number: 1)
    stage.arrival.move(to: 0.1)
    weak let pictures = stage.view.drawing.redraw.pictures
    try #require(pictures != nil)
    let shown = stage.view.contentView.bounds

    let hit = stage.view.drawing.hitTest(NSPoint(x: shown.midX, y: shown.midY))
    var own = stage.view.scene
    own.shapes[0].isSelected = true
    stage.view.show(own, change: nil)

    #expect(hit === stage.view.drawing)
    #expect(stage.view.arrival == nil)
    #expect(pictures == nil)
    #expect(stage.view.drawing.redraw.isHidden)
    stage.close()
  }

  /// Ways the canvas stops being seen while a redraw plays.
  nonisolated static let unseen: [(String, @MainActor (Stage) -> Void)] = [
    ("its window is covered", { stage in
      stage.view.isWindowSeen = { _ in
        false
      }
      NotificationCenter.default.post(
        name: NSWindow.didChangeOcclusionStateNotification,
        object: stage.window,
      )
    }),
    ("it leaves its window", { stage in
      stage.window.contentView = NSView()
    }),
  ]

  @Test(arguments: unseen)
  func `a redraw nobody can see ends at once, its pictures let go`(
    name: String,
    hide: @MainActor (Stage) -> Void,
  ) throws {
    let before = try RedrawStage.diagram()
    let stage = try Stage(before)
    let after = try RedrawStage.renamed(before)
    stage.view.land(from: before, to: after, number: 1)
    stage.arrival.move(to: 0.1)
    weak let pictures = stage.view.drawing.redraw.pictures
    try #require(pictures != nil)

    hide(stage)

    #expect(stage.view.arrival == nil, "\(name)")
    #expect(pictures == nil, "\(name)")
    stage.close()
  }

  /// A window by its size in points and pixels per point, and whether a redraw in it fades.
  struct Window: Sendable, CustomTestStringConvertible {
    let size: NSSize
    let backing: Double
    let fades: Bool

    var testDescription: String {
      "\(Int(size.width)) by \(Int(size.height)) at \(Int(backing))x"
    }
  }

  /// A full-screen window on a 6K display at 2x fades; one past 24 megapixels does not.
  nonisolated static let windows = [
    Window(size: NSSize(width: 3008, height: 1692), backing: 2, fades: true),
    Window(size: NSSize(width: 6000, height: 3600), backing: 1, fades: true),
    Window(size: NSSize(width: 3200, height: 1800), backing: 2, fades: false),
  ]

  @Test(arguments: windows)
  func `a redraw whose pictures would pass the pixel budget shows the scene after at once`(
    window: Window,
  ) throws {
    let size = window.size
    let backing = window.backing
    let fades = window.fades
    let before = try RedrawStage.diagram()
    let maker = CountingPictureMaker()
    let stage = try Stage(before, backingScale: backing)
    stage.view.redrawPictureMaker = maker
    stage.view.following = .person
    stage.window.setContentSize(size)
    stage.view.setFrameSize(size)
    let margin = Double(CanvasScrollView.redrawMargin)
    let shown = stage.view.contentView.bounds
    let pixels = ((shown.width + 2 * margin) * backing) * ((shown.height + 2 * margin) * backing)

    let after = try RedrawStage.renamed(before)
    stage.view.land(from: before, to: after, number: 1)

    #expect(CanvasScrollView.redrawPixelBudget == 24_000_000)
    #expect((pixels <= 24_000_000) == fades, "\(pixels)")
    #expect(maker.scales.count == (fades ? 2 : 0))
    #expect((stage.view.arrival == nil) != fades)
    #expect(stage.view.drawing.redraw.isHidden != fades)
    stage.close()
  }
}
