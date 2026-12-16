import CanvasRender
import CoreGeometry
import Testing
@testable import CanvasView

/// With Reduce Motion on, a following view is placed at once where the rule puts the new drawing,
/// with no glide, and the change then plays, reduced.
extension CanvasFollowGlideTests {
  @Test(arguments: followings)
  func `with less motion the view is placed at once, then the added box fades in`(
    following: CanvasScrollView.Following,
  ) throws {
    let edge = Edge(name: "grows down", before: [:], after: ["new": Point(x: 0, y: 400)])
    let stage = try Self.stage(edge, following: following, lessMotion: true)
    let plain = try Self.plain(edge, following: following)

    try Self.land(edge, on: stage)

    #expect(!stage.view.isGliding)
    #expect(stage.view.visibleArea == plain.view.visibleArea)
    #expect(stage.arrival.isHolding)
    #expect(try stage.look(of: "new") == ItemLook(opacity: 0, scale: 1))
    #expect(stage.view.following == following)
    stage.close()
    plain.close()
  }
}
