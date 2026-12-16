import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import SwiftUI
import Testing
@testable import AppUI
@testable import CanvasView

/// A document window, hosted in a window that is never shown: its toolbar in the Mac's own
/// bar beside the title, and its canvas's visible area below that bar.
@MainActor
struct DiagramWindowTests {
  private static func hosted() -> HostedWindow {
    HostedWindow(DiagramWindow(
      document: DiagramDocument(diagram: Diagram(title: "Empty", direction: .down)),
      isEditable: true,
    ))
  }

  /// The first canvas among the view's descendants.
  static func canvas(in view: NSView) -> CanvasScrollView? {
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
  func `the window's toolbar holds the add group in the middle and Undo and Redo after it`(
  ) throws {
    let hosted = Self.hosted()
    let toolbar = try #require(hosted.window.toolbar)
    let actions = ToolbarAction.adding + ToolbarAction.history + ToolbarAction.presence

    #expect(hosted.items.map(\.label) == actions.map(\.title))
    #expect(hosted.items.map(\.toolTip) == actions.map { $0.help(in: nil) })
    let middle = Set(hosted.items.prefix(ToolbarAction.adding.count).map(\.itemIdentifier))
    #expect(toolbar.centeredItemIdentifiers == middle)
    let all = toolbar.items.map(\.itemIdentifier)
    let lastAdd = try #require(all.firstIndex(of: hosted.items[4].itemIdentifier))
    let undo = try #require(all.firstIndex(of: hosted.items[5].itemIdentifier))
    #expect(all[lastAdd ..< undo].contains(.flexibleSpace))
  }

  @Test
  func `the document's title is still shown beside the toolbar`() throws {
    let hosted = Self.hosted()
    _ = try #require(hosted.window.toolbar)

    #expect(hosted.window.titleVisibility == .visible)
    #expect(hosted.window.title == "Diagram")
    #expect(hosted.window.toolbar?.isVisible == true)
  }

  @Test
  func `with the toolbar the canvas still runs under the bar and its visible area is below it`(
  ) throws {
    let hosted = Self.hosted()
    _ = try #require(hosted.window.toolbar)
    let canvas = try #require(Self.canvas(in: hosted.host))
    let window = hosted.window
    let bar = window.frame.height - window.contentLayoutRect.maxY
    try #require(bar > 0)

    #expect(canvas.convert(canvas.bounds, to: nil).height == window.frame.height)
    #expect(canvas.contentInsets.top == bar)
    let area = canvas.visibleArea
    #expect(abs(area.size.height - window.contentLayoutRect.height / canvas.magnification) < 0.001)
    #expect(abs(area.size.width - window.contentLayoutRect.width / canvas.magnification) < 0.001)
    let barBottom = canvas.contentView.convert(
      CGPoint(x: 0, y: window.contentLayoutRect.maxY),
      from: nil,
    )
    let underBar = CanvasArea.scenePoint(at: barBottom, in: canvas.scene)
    #expect(abs(area.origin.y - underBar.y) < 0.001)
  }

  /// The window's diagram, as its canvas answers from it.
  static func live(in view: NSView) throws -> LiveDiagram {
    try #require(canvas(in: view)?.editing as? LiveDiagram)
  }

  @Test
  func `a document window commits to its document, as one step on the undo manager`() throws {
    let inFile = try DropStage.diagram(placed: true)
    let document = DiagramDocument(diagram: inFile)
    let hosted = HostedWindow(DiagramWindow(document: document, isEditable: true))
    let live = try Self.live(in: hosted.host)
    try #require(live.document === document)

    try ArrangeStage.select(["c"], in: live)
    live.delete()

    #expect(document.diagram.shapes.map(\.id.rawValue) == ["a", "b"])
    #expect(live.undoManager?.undoActionName == "Delete")
  }

  @Test
  func `a new document object reaches the same window's diagram, which keeps its undo list`(
  ) throws {
    let inFile = try DropStage.diagram(placed: true)
    let host = NSHostingView(
      rootView: DiagramWindow(document: DiagramDocument(diagram: inFile), isEditable: true),
    )
    let window = NSWindow(
      contentRect: CGRect(x: 0, y: 0, width: 800, height: 600),
      styleMask: [.titled],
      backing: .buffered,
      defer: true,
    )
    window.isReleasedWhenClosed = false
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    let live = try Self.live(in: host)
    try ArrangeStage.select(["c"], in: live)
    live.delete()
    try #require(live.canUndo)
    let reloaded = DiagramDocument(diagram: inFile)

    host.rootView = DiagramWindow(document: reloaded, isEditable: true)
    host.layoutSubtreeIfNeeded()

    #expect(try Self.live(in: host) === live)
    #expect(live.document === reloaded)
    #expect(live.diagram == inFile)
    #expect(live.history.undoNames == [.delete, .outsideChange])
    #expect(window.contentView === host)
  }

  @Test
  func `a reload adding a box out of view reaches the canvas, which brings it into view`(
  ) throws {
    let inFile = try DropStage.diagram(placed: true)
    let host = NSHostingView(
      rootView: DiagramWindow(document: DiagramDocument(diagram: inFile), isEditable: true),
    )
    let window = NSWindow(
      contentRect: CGRect(x: 0, y: 0, width: 800, height: 600),
      styleMask: [.titled],
      backing: .buffered,
      defer: true,
    )
    window.isReleasedWhenClosed = false
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    let canvas = try #require(Self.canvas(in: host))
    canvas.prefersLessMotion = {
      true
    }
    let box = try #require(inFile.shapes.first)
    var newBox = box
    newBox.id = try DropStage.identifier("new")
    newBox.position = DiagramPosition(point: Point(x: 2000, y: 0), isPlacedByPerson: true)
    let reloaded = try DiagramDocument(diagram: inFile.applying([.addShape(newBox)]))

    host.rootView = DiagramWindow(document: reloaded, isEditable: true)
    host.layoutSubtreeIfNeeded()
    host.layoutSubtreeIfNeeded()

    let shown = try #require(canvas.scene.shapes.first { $0.id == newBox.id })
    let area = canvas.visibleArea
    #expect(
      shown.frame.minX >= area.minX && shown.frame.maxX <= area.maxX,
      "\(shown.frame) is not in \(area)",
    )
  }

  @Test
  func `a reload adding a box and its arrow holds both back while the canvas glides to them`(
  ) throws {
    let inFile = try DropStage.diagram(placed: true)
    let host = NSHostingView(
      rootView: DiagramWindow(document: DiagramDocument(diagram: inFile), isEditable: true),
    )
    let window = NSWindow(
      contentRect: CGRect(x: 0, y: 0, width: 800, height: 600),
      styleMask: [.titled],
      backing: .buffered,
      defer: true,
    )
    window.isReleasedWhenClosed = false
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    let canvas = try #require(Self.canvas(in: host))
    canvas.prefersLessMotion = {
      false
    }
    canvas.glidePlayer = { _, _ in
      // The glide is never played, so what it holds back stays held.
    }
    let box = try #require(inFile.shapes.first)
    var newBox = box
    newBox.id = try DropStage.identifier("new")
    newBox.position = DiagramPosition(point: Point(x: 2000, y: 0), isPlacedByPerson: true)
    var arrow = try #require(inFile.connectors.first)
    arrow.id = try DropStage.identifier("a--new")
    arrow.to = newBox.id
    let changed = try inFile.applying([.addShape(newBox), .addConnector(arrow)])

    host.rootView = DiagramWindow(document: DiagramDocument(diagram: changed), isEditable: true)
    host.layoutSubtreeIfNeeded()
    host.layoutSubtreeIfNeeded()

    #expect(canvas.drawing.looks[newBox.id]?.opacity == 0)
    #expect(canvas.drawing.looks[arrow.id]?.opacity == 0)
    window.close()
  }

  @Test
  func `the canvas is told how high a strip the floating bars cover along its bottom`() throws {
    let hosted = Self.hosted()
    hosted.layout()
    hosted.layout()

    let canvas = try #require(Self.canvas(in: hosted.host))
    #expect(canvas.coveredBottom > BottomBarsLayout.pillInset)
    #expect(canvas.coveredBottom < 120)
  }
}
