import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import SwiftUI

/// Hosts the AppKit scrolling view that draws a scene with the figures' pictures and the agents'
/// flags, hands it to the
/// zoom, if any, tells the pointer handler, if any, what the left button does, and hands it the
/// window's diagram, if any, to answer the Edit menu, and the cancel handler, while an arrow is
/// armed, Escape.
struct SceneCanvasRepresentable: NSViewRepresentable {
  let scene: DiagramScene
  var outsideChange: OutsideChange?
  let zoom: CanvasZoom?
  let onPointer: ((PointerInput) -> Void)?
  var onTextEdit: ((TextEditOutcome) -> Void)?
  var editing: (any CanvasEditing)?
  var onCancelLink: (() -> Void)?
  var coveredBottom: CGFloat = 0
  var pictures: [ItemIdentifier: FigurePicture] = [:]
  var flags: [AgentFlag] = []
  var grid: CanvasGrid?

  func makeNSView(context _: Context) -> CanvasScrollView {
    makeCanvas()
  }

  func updateNSView(
    _ view: CanvasScrollView,
    context _: Context,
  ) {
    update(view)
  }

  /// A canvas showing the scene, with the pointer handler, the diagram and the zoom.
  func makeCanvas() -> CanvasScrollView {
    let view = CanvasScrollView(scene: scene)
    view.seenChange = outsideChange?.number
    view.onPointer = onPointer
    view.onTextEdit = onTextEdit
    view.editing = editing
    view.onCancelLink = onCancelLink
    view.coveredBottom = coveredBottom
    view.drawing.pictures = pictures
    view.drawing.flags = flags
    view.grid = grid
    zoom?.attach(to: view)
    return view
  }

  /// Brings the canvas up to this scene, pointer handler, diagram and zoom.
  func update(_ view: CanvasScrollView) {
    view.show(scene, change: outsideChange)
    view.onPointer = onPointer
    view.onTextEdit = onTextEdit
    view.editing = editing
    view.onCancelLink = onCancelLink
    view.coveredBottom = coveredBottom
    view.drawing.pictures = pictures
    view.drawing.flags = flags
    view.grid = grid
    if let zoom, !zoom.isAttached(to: view) {
      zoom.attach(to: view)
    }
  }
}
