import CanvasRender
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// The owner an item changed out of view keeps until its ring has played or the item is let go.
struct UnseenChangesOwnersTests {
  private static let view = Rect(x: 0, y: 0, width: 800, height: 600)
  private static let inView = Rect(x: 100, y: 100, width: 100, height: 40)
  private static let outOfView = Rect(x: 1500, y: 100, width: 100, height: 40)
  private static let owner = ChangeOwner(agent: "agent-1", name: "Claude Code", color: .green)

  private static func far() throws -> ItemIdentifier {
    try ItemIdentifier(validating: "far")
  }

  /// A count holding the far item, changed by the owner out of view.
  private static func landed() throws -> UnseenChanges {
    var unseen = UnseenChanges()
    try unseen.land([far(): outOfView], in: view, owners: [far(): owner])
    return unseen
  }

  @Test
  func `an item counted keeps its owner while its ring waits and plays`() throws {
    var unseen = try Self.landed()
    #expect(try unseen.owners == [Self.far(): Self.owner])

    try unseen.look(at: Self.view, frames: [Self.far(): Self.inView])
    unseen.pass(0.4)

    #expect(try unseen.rings[Self.far()] != nil)
    #expect(try unseen.owners == [Self.far(): Self.owner])
  }

  @Test
  func `the owner goes once the ring has played out`() throws {
    var unseen = try Self.landed()
    try unseen.look(at: Self.view, frames: [Self.far(): Self.inView])

    unseen.pass(1)

    #expect(unseen.owners.isEmpty)
  }

  @Test
  func `the owner goes with an item removed or edited`() throws {
    var removed = try Self.landed()
    var edited = try Self.landed()

    removed.look(at: Self.view, frames: [:])
    try edited.edited([Self.far()])

    #expect(removed.owners.isEmpty)
    #expect(edited.owners.isEmpty)
  }

  @Test
  func `an item changed with no owner keeps none`() throws {
    var unseen = UnseenChanges()

    try unseen.land([Self.far(): Self.outOfView], in: Self.view)

    #expect(unseen.owners.isEmpty)
    #expect(unseen.count == 1)
  }

  @Test
  func `a ring asked for keeps the owner given`() throws {
    var unseen = UnseenChanges()

    try unseen.ring([Self.far()], owners: [Self.far(): Self.owner])

    #expect(try unseen.owners == [Self.far(): Self.owner])
  }
}
