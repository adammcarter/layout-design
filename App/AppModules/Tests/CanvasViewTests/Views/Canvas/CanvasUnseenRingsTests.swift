import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// An item changed out of view rings once as it first comes into view, by any route: the changes
/// chip's glide, a glide revealing added items, or the person's own scroll; under Reduce Motion
/// it does not ring.
@MainActor
struct CanvasUnseenRingsTests {
  /// A stage over the boxes and one far to the right, out of view, the person's view, with a hand
  /// playing the rings.
  @MainActor
  private struct Stage {
    static let far = Point(x: 1500, y: 0)

    let stage: ArrivalStage
    let rings: GlideHand

    var view: CanvasScrollView {
      stage.view
    }

    init(lessMotion: Bool = false) throws {
      stage = try ArrivalStage(
        ArrivalStage.diagram(adding: ["far": Self.far]),
        lessMotion: lessMotion,
      )
      stage.view.following = .person
      let rings = GlideHand()
      stage.view.unseenPlayer = { moveTo, end in
        rings.take(moveTo: moveTo, end: end)
      }
      self.rings = rings
    }

    /// Lands a rename of each named box and plays its motion out; the diagram renamed.
    @discardableResult
    func rename(_ names: [String]) throws -> Diagram {
      let before = try ArrivalStage.diagram(adding: ["far": Self.far])
      var after = before
      for name in names {
        var shape = try #require(after.shapes.first { $0.id.rawValue == name })
        shape.title = "Renamed"
        after = try after.applying([.changeShape(shape)])
      }
      view.land(from: before, to: after, number: 1)
      stage.arrival.end()
      return after
    }

    /// Scrolls the view across by the distance, as the person's own pan does.
    func scroll(by distance: CGFloat) {
      var shown = view.contentView.bounds
      shown.origin.x += distance
      view.contentView.scroll(to: shown.origin)
      view.reflectScrolledClipView(view.contentView)
    }

    func ring(round name: String) throws -> Double? {
      try view.drawing.unseenRings[ItemIdentifier(validating: name)]
    }

    func close() {
      stage.close()
    }
  }

  @Test
  func `brought into view by the chip, a changed box rings once as the glide ends`() throws {
    let stage = try Stage()
    try stage.rename(["far", "a"])
    try #require(stage.view.unseen.count == 1)

    stage.view.showUnseen()
    try #require(stage.view.isGliding)
    stage.stage.glide.move(to: 1)
    let ringGliding = try stage.ring(round: "far")
    stage.stage.glide.end()
    stage.rings.move(to: 0.3)
    let partWay = try stage.ring(round: "far")
    let inView = try stage.ring(round: "a")
    stage.rings.move(to: 0.85)

    #expect(ringGliding == nil)
    #expect(partWay == 1)
    #expect(inView == nil)
    #expect(try stage.ring(round: "far") == nil)
    stage.close()
  }

  @Test
  func `scrolled into view by the person, a changed box rings once, and not again`() throws {
    let stage = try Stage()
    try stage.rename(["far"])

    stage.scroll(by: 1000)
    stage.rings.move(to: 0.3)
    let partWay = try stage.ring(round: "far")
    stage.rings.end()
    let ended = try stage.ring(round: "far")
    stage.scroll(by: -1000)
    stage.scroll(by: 1000)
    stage.rings.move(to: 0.3)

    #expect(partWay == 1)
    #expect(ended == nil)
    #expect(try stage.ring(round: "far") == nil)
    #expect(!stage.view.unseen.hasRings)
    stage.close()
  }

  @Test
  func `brought into view by a glide revealing added boxes, a changed box rings as it ends`(
  ) throws {
    let stage = try Stage()
    let renamed = try stage.rename(["far"])
    let added = try renamed.applying([
      .addShape(DragStage.boxes(["new": Point(x: 1500, y: 200)]).shapes[0]),
    ])

    stage.view.land(from: renamed, to: added, number: 2)
    try #require(stage.view.isGliding)
    stage.stage.glide.end()
    stage.rings.move(to: 0.3)

    #expect(try stage.ring(round: "far") == 1)
    stage.close()
  }

  @Test
  func `with Reduce Motion a changed box scrolled into view rings once, as with motion`(
  ) throws {
    let stage = try Stage(lessMotion: true)
    try stage.rename(["far"])
    try #require(stage.view.unseen.count == 1)

    stage.scroll(by: 1000)
    stage.rings.move(to: 0.3)
    let partWay = try stage.ring(round: "far")
    stage.rings.end()

    #expect(stage.view.unseen.isEmpty)
    #expect(partWay == 1)
    #expect(try stage.ring(round: "far") == nil)
    #expect(!stage.view.unseen.hasRings)
    stage.close()
  }
}
