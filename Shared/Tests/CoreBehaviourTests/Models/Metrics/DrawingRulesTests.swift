import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct DrawingRulesTests {
  private static let badgeColor = DiagramColor(
    red: 1,
    green: 0.2,
    blue: 0.2,
    opacity: 1,
  )

  @Test(arguments: [0.5, 1.25, 3])
  func `a badge draws a connector's line in its colour and at least 1.5 wide`(
    storedWidth: Double,
  ) throws {
    var stored = try Sample.connector("c", from: "a", to: "b")
    stored.line.width = storedWidth
    stored.badge = DiagramBadge(text: "NEW", color: Self.badgeColor)

    let line = try Sample.sceneConnector(stored).line

    #expect(line.color == Self.badgeColor)
    #expect(line.width == max(storedWidth, 1.5))
    #expect(line.pattern == .solid)
  }

  @Test(arguments: [true, false])
  func `a crossed-out connector has a dashed line and its label struck through`(
    isCrossedOut: Bool,
  ) throws {
    var stored = try Sample.connector("c", from: "a", to: "b", label: "calls", subtitle: "HTTP")
    stored.isCrossedOut = isCrossedOut

    let connector = try Sample.sceneConnector(stored)

    #expect(connector.line.pattern == (isCrossedOut ? .dashed : .solid))
    #expect(connector.label?.texts.map(\.isStruckThrough) == [isCrossedOut, false])
  }

  @Test
  func `an icon has no colour when its shape stores no outline colour`() throws {
    var shape = try Sample.shape("a", icon: .hexagon, at: .zero)
    shape.outline.color = nil

    let icon = try #require(Sample.sceneShape(shape).icon)

    #expect(icon.color == nil)
  }

  @Test
  func `an icon is drawn in the stored outline colour at full opacity`() throws {
    let shape = try Sample.shape("a", icon: .hexagon, at: .zero)

    let icon = try #require(Sample.sceneShape(shape).icon)

    var expected = Sample.outline.color
    expected?.opacity = 1
    #expect(icon.color == expected)
  }

  @Test
  func `the icon keeps the stored outline colour when a badge recolours the outline`() throws {
    var shape = try Sample.shape("a", icon: .hexagon, at: .zero)
    shape.badge = DiagramBadge(text: "NEW", color: Self.badgeColor)

    let scene = try Sample.sceneShape(shape)

    #expect(scene.outline.color == Self.badgeColor)
    #expect(scene.icon?.color?.red == Sample.outline.color?.red)
    #expect(scene.icon?.color?.opacity == 1)
  }

  @Test(arguments: [0.5, 1, 1.5, 3])
  func `a badge draws the outline in its colour and at least 1.5 wide`(storedWidth: Double) throws {
    var shape = try Sample.shape("a", at: .zero)
    shape.outline.width = storedWidth
    shape.badge = DiagramBadge(text: "NEW", color: Self.badgeColor)

    let outline = try Sample.sceneShape(shape).outline

    #expect(outline.color == Self.badgeColor)
    #expect(outline.width == max(1.5, storedWidth))
    #expect(outline.pattern == .solid)
  }

  @Test(arguments: [LinePattern.solid, .dashed, .dotted])
  func `without a badge or crossing out the stored outline is drawn`(pattern: LinePattern) throws {
    var shape = try Sample.shape("a", subtitle: "de", at: .zero)
    shape.outline.pattern = pattern

    let scene = try Sample.sceneShape(shape)

    #expect(scene.outline == shape.outline)
    #expect(scene.texts.allSatisfy { !$0.isStruckThrough })
  }

  @Test(arguments: [LinePattern.solid, .dotted])
  func `a crossed-out shape is drawn dashed with its title struck through`(
    pattern: LinePattern,
  ) throws {
    var shape = try Sample.shape("a", subtitle: "de", at: .zero)
    shape.outline.pattern = pattern
    shape.isCrossedOut = true

    let scene = try Sample.sceneShape(shape)

    #expect(scene.outline.pattern == .dashed)
    #expect(scene.outline.color == shape.outline.color)
    #expect(scene.texts.map(\.isStruckThrough) == [true, false])
  }

  @Test
  func `the stored fill is drawn untouched under every rule`() throws {
    var shape = try Sample.shape("a", icon: .cloud, at: .zero)
    shape.badge = DiagramBadge(text: "REMOVED", color: Self.badgeColor)
    shape.isCrossedOut = true

    #expect(try Sample.sceneShape(shape).fill == Sample.fill)
  }
}
