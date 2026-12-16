import AppKit
import CoreBehaviour
import CoreDiagram
import SwiftUI
import Testing
@testable import AppUI
@testable import CanvasView

@MainActor
struct DiagramViewerContentTests {
  /// The canvas in the view, hosted as a window's content in a window that is never shown.
  private static func hostedCanvas(
    of view: some View,
  ) throws -> (NSWindow, CanvasScrollView) {
    let window = NSWindow(
      contentRect: CGRect(x: 0, y: 0, width: 800, height: 600),
      styleMask: [.titled],
      backing: .buffered,
      defer: true,
    )
    window.isReleasedWhenClosed = false
    let host = NSHostingView(rootView: view)
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    return try (window, #require(canvas(in: host)))
  }

  /// The first canvas among the view's descendants.
  private static func canvas(in view: NSView) -> CanvasScrollView? {
    if let canvas = view as? CanvasScrollView {
      return canvas
    }
    for subview in view.subviews {
      if let canvas = canvas(in: subview) {
        return canvas
      }
    }
    return nil
  }

  @Test
  func `the window's content hands its diagram to the canvas, which has the focus`() throws {
    let live = LiveDiagram(diagram: Diagram(title: "Empty", direction: .down))
    let content = DiagramViewerContent(scene: live.scene, editing: live) { _ in
      // No pointer.
    } onTextEdit: { _ in
      // No text.
    }

    let (window, canvas) = try Self.hostedCanvas(of: content)

    #expect(canvas.editing === live)
    #expect(window.firstResponder === canvas)
  }

  @Test
  func `a document window's canvas answers from the window's own diagram`() throws {
    let window = DiagramWindow(
      document: DiagramDocument(diagram: Diagram(title: "Empty", direction: .down)),
      isEditable: true,
    )

    let (_, canvas) = try Self.hostedCanvas(of: window)

    #expect(canvas.editing is LiveDiagram)
  }

  @Test
  func `after a reload the canvas is handed the new scene and the change from outside together`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let (window, canvas) = try Self.hostedCanvas(of: DiagramWindowContentStandIn(live: live))
    canvas.prefersLessMotion = {
      true
    }
    let host = try #require(window.contentView as? NSHostingView<DiagramWindowContentStandIn>)

    try stage.reload(live.diagram.applying([.setTitle("Saved elsewhere")]))
    host.rootView = DiagramWindowContentStandIn(live: live)
    host.layoutSubtreeIfNeeded()

    let change = try #require(live.outsideChange)
    #expect(canvas.seenChange == change.number)
    #expect(canvas.scene == live.scene)
    window.close()
    await stage.end()
  }
}
