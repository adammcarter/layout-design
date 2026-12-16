import CoreDiagram
import CorePresets
import Testing

struct BadgePresetTests {
  @Test(arguments: BadgePreset.allCases)
  func `a word turns back into its badge`(badge: BadgePreset) throws {
    #expect(try BadgePreset(word: badge.word) == badge)
  }

  @Test(arguments: ["", "New", "NEW", "deleted", "new "])
  func `an unknown word is refused carrying the word`(word: String) {
    #expect(throws: PresetError.unknownBadgePreset(word)) {
      try BadgePreset(word: word)
    }
  }

  @Test(
    arguments: BadgePreset.allCases,
    ShapePreset.allCases,
  )
  func `a badge on a shape reads back and touches nothing but badge and crossing out`(
    badge: BadgePreset,
    preset: ShapePreset,
  ) throws {
    let original = try Sample.shape(preset)
    var shape = original

    badge.apply(to: &shape)

    #expect(BadgePreset(describing: shape) == badge)
    #expect(shape.isCrossedOut == (badge == .removed))
    shape.badge = original.badge
    shape.isCrossedOut = original.isCrossedOut
    #expect(shape == original)
  }

  @Test(
    arguments: BadgePreset.allCases,
    ConnectorPreset.allCases,
  )
  func `a badge on a connector reads back and touches nothing but badge and crossing out`(
    badge: BadgePreset,
    preset: ConnectorPreset,
  ) throws {
    let original = try Sample.connector(preset)
    var connector = original

    badge.apply(to: &connector)

    #expect(BadgePreset(describing: connector) == badge)
    #expect(connector.isCrossedOut == (badge == .removed))
    connector.badge = original.badge
    connector.isCrossedOut = original.isCrossedOut
    #expect(connector == original)
  }

  @Test(arguments: BadgePreset.allCases)
  func `apply then clear restores the exact item`(badge: BadgePreset) throws {
    let originalShape = try Sample.shape(.service)
    let originalConnector = try Sample.connector(.async)
    var shape = originalShape
    var connector = originalConnector

    badge.apply(to: &shape)
    badge.apply(to: &connector)
    BadgePreset.clear(from: &shape)
    BadgePreset.clear(from: &connector)

    #expect(shape == originalShape)
    #expect(connector == originalConnector)
  }

  @Test(arguments: BadgePreset.allCases)
  func `a recoloured shape marked and then unmarked is as it was and keeps its colour word`(
    badge: BadgePreset,
  ) throws {
    var shape = try Sample.shape(.service)
    ColorName.red.apply(to: &shape)
    let recoloured = shape

    badge.apply(to: &shape)

    #expect(shape.fill == recoloured.fill)
    #expect(shape.outline == recoloured.outline)
    #expect(ColorName(describing: shape) == .red)

    BadgePreset.clear(from: &shape)

    #expect(shape == recoloured)
    #expect(ColorName(describing: shape) == .red)
  }

  @Test(arguments: BadgePreset.allCases)
  func `crossing out is not consulted when reading a badge back`(badge: BadgePreset) throws {
    var shape = try Sample.shape(.queue)
    badge.apply(to: &shape)
    shape.isCrossedOut.toggle()

    #expect(BadgePreset(describing: shape) == badge)
  }

  @Test(arguments: BadgePreset.allCases)
  func `a badge changed by hand reads back as no badge word`(badge: BadgePreset) throws {
    var shape = try Sample.shape(.queue)
    var connector = try Sample.connector(.data)
    badge.apply(to: &shape)
    badge.apply(to: &connector)
    shape.badge?.text += "!"
    connector.badge?.color.opacity = 0.5

    #expect(BadgePreset(describing: shape) == nil)
    #expect(BadgePreset(describing: connector) == nil)
  }

  @Test
  func `an item with no badge reads back as no badge word`() throws {
    #expect(try BadgePreset(describing: Sample.shape(.client)) == nil)
    #expect(try BadgePreset(describing: Sample.connector(.plain)) == nil)
  }
}
