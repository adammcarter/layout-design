import AppKit
import CoreGeometry
import Testing
@testable import AppUI
@testable import CanvasView

/// A canvas for the window's diagram, 800 by 600 and scrolled away from the drawing's middle,
/// and a zoom that reads it: what a toolbar button acts on in a window.
@MainActor
struct AttachedZoom {
  let canvas: CanvasScrollView
  let zoom: CanvasZoom

  /// The middle of what the canvas shows, in the scene's units.
  let middle: Point

  init(for live: LiveDiagram) throws {
    let canvas = CanvasScrollView(scene: live.baseScene)
    canvas.setFrameSize(CGSize(width: 800, height: 600))
    canvas.layoutSubtreeIfNeeded()
    var shown = canvas.contentView.bounds
    shown.origin.x -= 300
    shown.origin.y -= 250
    canvas.contentView.scroll(to: shown.origin)
    canvas.reflectScrolledClipView(canvas.contentView)
    let zoom = CanvasZoom()
    zoom.attach(to: canvas)
    let middle = try #require(zoom.visibleArea).center
    try #require(middle != live.baseScene.bounds?.center)
    try #require(canvas.following == .opening)
    self.canvas = canvas
    self.zoom = zoom
    self.middle = middle
  }
}
