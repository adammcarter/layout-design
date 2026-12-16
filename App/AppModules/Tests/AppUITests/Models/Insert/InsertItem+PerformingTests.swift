import AppKit
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import AppUI
@testable import CanvasView

/// Each item of the Insert menu, chosen in a window whose canvas a zoom reads, inserts its own
/// thing around the middle of what the canvas shows and holds the canvas where it is.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct InsertItemPerformingTests {
  @Test(arguments: InsertItem.all)
  func `an item inserts its own thing around the middle of what the canvas shows, holding it`(
    item: InsertItem,
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramDeleteTests.select(["a", "b"], in: live)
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

    item.perform(in: live, zoom: zoom)

    #expect(stage.undoManager.steps == 1)
    #expect(canvas.following == .person)
    let scene = live.baseScene
    switch item {
    case let .box(preset), let .shape(preset):
      let shape = try #require(live.diagram.shapes.last)
      #expect(shape.presetName?.rawValue == preset.word)
      #expect(scene.shapes.first { $0.id == shape.id }?.frame.center == middle)
    case .text:
      let shape = try #require(live.diagram.shapes.last)
      #expect(shape.presetName?.rawValue == "text")
      #expect(scene.shapes.first { $0.id == shape.id }?.frame.center == middle)
    case .note:
      let note = try #require(live.diagram.notes.last)
      #expect(scene.notes.first { $0.id == note.id }?.frame.center == middle)
    case .connect:
      #expect(live.diagram.connectors.map(\.id.rawValue) == ["a--b", "a--b-2"])
    }
    await stage.end()
  }
}
