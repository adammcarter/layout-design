import CoreDiagram
import CoreGeometry
import Testing
@testable import AppUI

/// The window's Recent Changes: the lines of each change from outside, newest change first, a
/// big change as one line, and at most fifty lines.
struct RecentChangesTests {
  private typealias Shop = ChangeDiagrams

  /// The shop with boxes `box1` to `boxN` added, titled "Box 1" and on.
  private static func adding(_ count: Int) throws -> Diagram {
    var diagram = try Shop.shop()
    for index in 1 ... count {
      try diagram = diagram.applying([.addShape(Shop.box("box\(index)", title: "Box \(index)"))])
    }
    return diagram
  }

  @Test
  func `each change's lines go on top, newest change first, in the change's own order`() throws {
    var log = RecentChanges()
    let shop = try Shop.shop()
    let first = try Self.adding(1)
    let second = try Self.adding(2)

    log.record(from: shop, to: first)
    log.record(from: first, to: second)

    #expect(log.lines.map(\.words) == ["Added Box 2", "Added Box 1"])
    #expect(log.lines.map(\.kind) == [.added, .added])
    #expect(Set(log.lines.map(\.id)).count == 2)
  }

  @Test(arguments: [(8, 8), (9, 1), (34, 1)])
  func `a change of more than eight lines is one line counting them, which shows nothing`(
    added: Int,
    kept: Int,
  ) throws {
    var log = RecentChanges()

    try log.record(from: Shop.shop(), to: Self.adding(added))

    #expect(log.lines.count == kept)
    if added > 8 {
      #expect(log.lines.first?.words == "Changed \(added) items")
      #expect(log.lines.first?.item == nil)
      #expect(log.lines.first?.kind == .summary)
    }
  }

  @Test
  func `at most fifty lines are kept, the oldest dropping`() throws {
    var log = RecentChanges()
    var diagram = try Shop.shop()

    for index in 1 ... 55 {
      let next = try diagram.applying([.addShape(Shop.box("box\(index)", title: "Box \(index)"))])
      log.record(from: diagram, to: next)
      diagram = next
    }

    #expect(log.lines.count == 50)
    #expect(log.lines.first?.words == "Added Box 55")
    #expect(log.lines.last?.words == "Added Box 6")
  }

  @Test
  func `a change a person would not notice adds nothing`() throws {
    var log = RecentChanges()
    let before = try Shop.shop()
    let after = try Shop.shop { parts in
      parts.shapes[0].position = nil
    }

    log.record(from: before, to: after)

    #expect(log.lines.isEmpty)
  }

  @Test
  func `an arrow's line shows the boxes at its ends, any other item itself, a gone one nothing`(
  ) throws {
    let shop = try Shop.shop()

    let arrow = try RecentChanges.items(showing: Shop.identifier("web--bank"), in: shop)
    let box = try RecentChanges.items(showing: Shop.identifier("bank"), in: shop)
    let gone = try RecentChanges.items(showing: Shop.identifier("gone"), in: shop)

    #expect(try arrow == [Shop.identifier("web"), Shop.identifier("bank")])
    #expect(try box == [Shop.identifier("bank")])
    #expect(gone.isEmpty)
  }
}
