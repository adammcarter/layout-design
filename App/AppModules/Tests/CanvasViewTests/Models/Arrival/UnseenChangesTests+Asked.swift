import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// An item the person asks to be shown rings once as it is in view, without being counted.
extension UnseenChangesTests {
  @Test
  func `an item asked for waits to ring and is not counted`() throws {
    var unseen = UnseenChanges()
    let item = try ItemIdentifier(validating: "asked")

    unseen.ring([item])

    #expect(unseen.isEmpty)
    #expect(unseen.hasRings)
  }

  @Test
  func `an item asked for rings once it is in view`() throws {
    var unseen = UnseenChanges()
    let item = try ItemIdentifier(validating: "asked")
    unseen.ring([item])

    let began = unseen.look(at: Self.view, frames: [item: Self.inView])
    unseen.pass(0.3)

    #expect(began)
    #expect(unseen.rings[item] != nil)
  }

  @Test
  func `an item asked for again while it rings rings again from its start`() throws {
    var unseen = UnseenChanges()
    let item = try ItemIdentifier(validating: "asked")
    unseen.ring([item])
    unseen.look(at: Self.view, frames: [item: Self.inView])
    unseen.pass(0.7)

    unseen.ring([item])
    let began = unseen.look(at: Self.view, frames: [item: Self.inView])

    #expect(began)
  }
}
