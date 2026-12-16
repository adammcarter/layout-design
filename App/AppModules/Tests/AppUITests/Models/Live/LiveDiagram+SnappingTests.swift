import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Foundation
import Testing
@testable import AppUI

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramSnappingTests {
  /// The guide a drag of `a` by 104 across and 60 down shows in `DropStage`'s placed row:
  /// the right of `a` clicked into line with the left of `b`, from `b`'s top to `a`'s
  /// bottom.
  private static let guide = SceneGuide(start: Point(x: 200, y: 0), end: Point(x: 200, y: 100))

  @Test
  func `a snapped drag shows its guide without working the scene out again for it`() throws {
    let measurer = MockTextMeasurer()
    let diagram = try DropStage.diagram(placed: true)
    let live = LiveDiagram(diagram: diagram, measurer: measurer)
    try #require(live.scene.guides.isEmpty)
    let start = try DropStage.middle(of: "a", in: live)

    live.pointer(.pressed(point: start, slop: 3, extending: false))
    live.pointer(.moved(to: DropStage.moved(start, by: 104, 60)))
    let snapped = live.scene
    let measured = measurer.timesMeasured
    live.pointer(.moved(to: DropStage.moved(start, by: 97, 60)))

    #expect(snapped.guides == [Self.guide])
    #expect(live.scene == snapped)
    #expect(measurer.timesMeasured == measured)
    #expect(DropStage.frames(in: live.scene)["a"]?.origin == Point(x: 100, y: 60))
  }

  @Test
  func `the drop saves the box in line where it was shown, and the guides go at the release`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let end = try DropStage.drag("a", by: Point(x: 104, y: 60), in: live)
    let preview = live.scene
    try #require(preview.guides == [Self.guide])

    live.pointer(.released(point: end))
    #expect(live.scene.guides.isEmpty)

    let saved = try #require(live.diagram.shapes.first { $0.id.rawValue == "a" })
    #expect(saved.position?.point == Point(x: 100, y: 60))
    #expect(live.scene.shapes == preview.shapes)
    #expect(live.scene.guides.isEmpty)
    await stage.end()
  }

  @Test
  func `the guides go when a new document ends the drag`() throws {
    let diagram = try DropStage.diagram(placed: true)
    let live = LiveDiagram(diagram: diagram, measurer: MockTextMeasurer())
    _ = try DropStage.drag("a", by: Point(x: 104, y: 60), in: live)
    try #require(!live.scene.guides.isEmpty)

    try live.load(
      DiagramDocument(diagram: diagram.applying([.remove(DropStage.identifier("a"))])),
      undoManager: UndoManager(),
      isEditable: true,
    )

    #expect(live.scene.guides.isEmpty)
  }
}
