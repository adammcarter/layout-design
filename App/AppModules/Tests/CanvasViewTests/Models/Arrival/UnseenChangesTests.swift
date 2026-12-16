import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// The items a change from outside altered out of view, counted until the person sees them,
/// removes them or edits them.
struct UnseenChangesTests {
  static let view = Rect(x: 0, y: 0, width: 800, height: 600)
  static let inView = Rect(x: 100, y: 100, width: 100, height: 40)
  static let partlyInView = Rect(x: 760, y: 100, width: 100, height: 40)
  static let outOfView = Rect(x: 1500, y: 100, width: 100, height: 40)

  private static func identifier(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  @Test
  func `an item changed out of view is counted`() throws {
    var unseen = UnseenChanges()

    try unseen.land([Self.identifier("far"): Self.outOfView], in: Self.view)

    #expect(unseen.count == 1)
    #expect(try unseen.items == [Self.identifier("far")])
  }

  @Test(arguments: [inView, partlyInView])
  func `an item changed with any part in view is not counted`(frame: Rect) throws {
    var unseen = UnseenChanges()

    try unseen.land([Self.identifier("near"): frame], in: Self.view)

    #expect(unseen.isEmpty)
  }

  @Test
  func `the same item changed twice counts once`() throws {
    var unseen = UnseenChanges()
    let far = try Self.identifier("far")

    unseen.land([far: Self.outOfView], in: Self.view)
    unseen.land([far: Self.outOfView], in: Self.view)

    #expect(unseen.count == 1)
  }

  @Test
  func `an item coming into view is no longer counted`() throws {
    var unseen = UnseenChanges()
    let far = try Self.identifier("far")
    let other = try Self.identifier("other")
    unseen.land(
      [far: Self.outOfView, other: Self.outOfView.offsetBy(horizontal: 0, vertical: 900)],
      in: Self.view,
    )
    try #require(unseen.count == 2)

    unseen.look(
      at: Self.view.offsetBy(horizontal: 1000, vertical: 0),
      frames: [far: Self.outOfView, other: Self.outOfView.offsetBy(horizontal: 0, vertical: 900)],
    )

    #expect(unseen.items == [other])
  }

  @Test
  func `an item removed is no longer counted`() throws {
    var unseen = UnseenChanges()
    let far = try Self.identifier("far")
    unseen.land([far: Self.outOfView], in: Self.view)

    unseen.look(at: Self.view, frames: [:])

    #expect(unseen.isEmpty)
  }

  @Test
  func `the person's own edit of an item no longer counts it`() throws {
    var unseen = UnseenChanges()
    let far = try Self.identifier("far")
    let other = try Self.identifier("other")
    unseen.land([far: Self.outOfView, other: Self.outOfView], in: Self.view)

    unseen.edited([far])

    #expect(unseen.items == [other])
  }

  @Test
  func `shown, nothing is counted`() throws {
    var unseen = UnseenChanges()
    try unseen.land([Self.identifier("far"): Self.outOfView], in: Self.view)

    unseen.clear()

    #expect(unseen.isEmpty)
  }

  @Test
  func `the change ring plays once round an item as it comes into view`() throws {
    var unseen = UnseenChanges()
    let far = try Self.identifier("far")
    unseen.land([far: Self.outOfView], in: Self.view)
    #expect(unseen.rings.isEmpty)

    let isBegun = unseen.look(at: Self.outOfView, frames: [far: Self.outOfView])
    unseen.pass(0.3)
    let partWay = unseen.rings
    unseen.pass(0.5)

    #expect(isBegun)
    #expect(partWay == [far: 1])
    #expect(unseen.rings.isEmpty)
    #expect(!unseen.hasRings)
  }

  @Test
  func `an item shown by the chip still rings when it comes into view`() throws {
    var unseen = UnseenChanges()
    let far = try Self.identifier("far")
    unseen.land([far: Self.outOfView], in: Self.view)
    unseen.clear()

    unseen.look(at: Self.outOfView, frames: [far: Self.outOfView])
    unseen.pass(0.3)

    #expect(unseen.isEmpty)
    #expect(unseen.rings == [far: 1])
  }

  @Test
  func `no ring begins while told not to start them yet, and it waits`() throws {
    var unseen = UnseenChanges()
    let far = try Self.identifier("far")
    unseen.land([far: Self.outOfView], in: Self.view)

    let isBegun = unseen.look(
      at: Self.outOfView,
      frames: [far: Self.outOfView],
      startingRings: false,
    )
    unseen.pass(0.3)

    #expect(!isBegun)
    #expect(unseen.isEmpty)
    #expect(unseen.rings.isEmpty)
    #expect(unseen.hasRings)
  }

  @Test
  func `an item rings once per change, not again when it comes back into view`() throws {
    var unseen = UnseenChanges()
    let far = try Self.identifier("far")
    unseen.land([far: Self.outOfView], in: Self.view)
    unseen.look(at: Self.outOfView, frames: [far: Self.outOfView])
    unseen.pass(1)
    unseen.look(at: Self.view, frames: [far: Self.outOfView])

    let isBegun = unseen.look(at: Self.outOfView, frames: [far: Self.outOfView])

    #expect(!isBegun)
    #expect(!unseen.hasRings)
  }

  @Test(arguments: [false, true])
  func `a ring waiting or playing goes at once when its item is removed or edited`(
    isInView: Bool,
  ) throws {
    var removed = UnseenChanges()
    var edited = UnseenChanges()
    let far = try Self.identifier("far")
    removed.land([far: Self.outOfView], in: Self.view)
    edited.land([far: Self.outOfView], in: Self.view)
    if isInView {
      removed.look(at: Self.outOfView, frames: [far: Self.outOfView])
      edited.look(at: Self.outOfView, frames: [far: Self.outOfView])
    }

    removed.look(at: Self.view, frames: [:])
    edited.edited([far])

    #expect(!removed.hasRings)
    #expect(!edited.hasRings)
  }

  @Test
  func `an item changed again out of view while it rings is counted and waits again`() throws {
    var unseen = UnseenChanges()
    let far = try Self.identifier("far")
    unseen.land([far: Self.outOfView], in: Self.view)
    unseen.look(at: Self.outOfView, frames: [far: Self.outOfView])
    unseen.pass(0.2)

    unseen.land([far: Self.outOfView], in: Self.view)

    #expect(unseen.items == [far])
    #expect(unseen.rings.isEmpty)
    #expect(unseen.hasRings)
  }
}
