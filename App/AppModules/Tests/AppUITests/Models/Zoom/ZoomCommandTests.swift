import AppKit
import CoreBehaviour
import CoreGeometry
import SwiftUI
import Testing
@testable import AppUI
@testable import CanvasView

/// The zoom commands of the View menu and the zoom pill's list: their order, titles and
/// shortcuts, when they are dimmed, and what choosing one does to a real canvas.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct ZoomCommandTests {
  /// Something selected: 400 + 80 across fills the 800 of room at 800 / 480.
  private static let selection = Rect(x: 1000, y: 700, width: 400, height: 100)

  /// A canvas 800 by 600 in no window, so a zoom happens at once, with the zoom that reads it.
  private static func attached() -> (zoom: CanvasZoom, view: CanvasScrollView) {
    let scene = DiagramScene(
      shapes: [],
      connectors: [],
      notes: [],
      bounds: Rect(x: 0, y: 0, width: 3120, height: 2320),
    )
    let view = CanvasScrollView(scene: scene)
    view.setFrameSize(CGSize(width: 800, height: 600))
    view.layoutSubtreeIfNeeded()
    let zoom = CanvasZoom()
    zoom.attach(to: view)
    return (zoom, view)
  }

  @Test
  func `the View menu has Zoom to Selection between Actual Size and Zoom to Fit`() {
    #expect(ZoomCommand.viewMenu == [
      .zoomIn,
      .zoomOut,
      .actualSize,
      .zoomToSelection,
      .zoomToFit,
    ])
  }

  /// A command and the title and shortcut it has in the menu.
  struct Item: CustomTestStringConvertible, Sendable {
    let command: ZoomCommand
    let title: String
    let shortcut: KeyboardShortcut?

    var testDescription: String {
      title
    }
  }

  @Test(
    arguments: [
      Item(
        command: .zoomIn,
        title: "Zoom In",
        shortcut: KeyboardShortcut("+", modifiers: .command),
      ),
      Item(
        command: .zoomOut,
        title: "Zoom Out",
        shortcut: KeyboardShortcut("-", modifiers: .command),
      ),
      Item(
        command: .actualSize,
        title: "Actual Size",
        shortcut: KeyboardShortcut("0", modifiers: .command),
      ),
      Item(command: .zoomToSelection, title: "Zoom to Selection", shortcut: nil),
      Item(
        command: .zoomToFit,
        title: "Zoom to Fit",
        shortcut: KeyboardShortcut("1", modifiers: .command),
      ),
    ],
  )
  func `each command has its title and its shortcut, Zoom to Selection none`(item: Item) {
    #expect(item.command.title == item.title)
    #expect(item.command.shortcut == item.shortcut)
  }

  @Test
  func `every command is dimmed with no diagram open`() {
    for command in ZoomCommand.viewMenu {
      #expect(!command.isEnabled(zoom: nil, selection: Self.selection), "\(command)")
    }
  }

  @Test
  func `the Zoom to Selection item is dimmed with nothing selected, enabled with something`() {
    let (zoom, _) = Self.attached()

    #expect(!ZoomCommand.zoomToSelection.isEnabled(zoom: zoom, selection: nil))
    #expect(ZoomCommand.zoomToSelection.isEnabled(zoom: zoom, selection: Self.selection))
  }

  @Test
  func `the other commands do not wait for a selection`() {
    let (zoom, _) = Self.attached()

    for command in [ZoomCommand.zoomIn, .zoomOut, .actualSize, .zoomToFit] {
      #expect(command.isEnabled(zoom: zoom, selection: nil), "\(command)")
    }
  }

  @Test
  func `choosing Zoom to Selection shows the selection's bounds in the middle of the canvas`(
  ) throws {
    let (zoom, view) = Self.attached()

    ZoomCommand.zoomToSelection.perform(on: zoom, selection: Self.selection)

    let shown = try #require(zoom.visibleArea)
    #expect(abs(view.magnification - 800.0 / 480) < 0.01, "at \(view.magnification)")
    #expect(abs(shown.center.x - Self.selection.center.x) < 0.01, "\(shown)")
    #expect(abs(shown.center.y - Self.selection.center.y) < 0.01, "\(shown)")
  }

  @Test
  func `choosing Zoom to Selection with nothing selected leaves the canvas be`() {
    let (zoom, view) = Self.attached()
    let before = view.contentView.bounds

    ZoomCommand.zoomToSelection.perform(on: zoom, selection: nil)

    #expect(view.magnification == 1)
    #expect(view.contentView.bounds == before)
  }
}
