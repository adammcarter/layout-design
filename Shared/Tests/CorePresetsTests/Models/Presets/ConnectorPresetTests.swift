import CoreDiagram
import CorePresets
import Testing

struct ConnectorPresetTests {
  @Test(
    arguments: ConnectorPreset.allCases,
    ConnectorEnds.allCases,
  )
  func `every preset with any ends and badge gives a connector a diagram accepts`(
    preset: ConnectorPreset,
    ends: ConnectorEnds,
  ) throws {
    var connector = try Sample.connector(preset)
    ends.apply(to: &connector)
    #expect(try Sample.diagram(holding: connector).connectors == [connector])

    for badge in BadgePreset.allCases {
      var badged = connector
      badge.apply(to: &badged)

      let diagram = try Sample.diagram(holding: badged)

      #expect(diagram.connectors == [badged])
    }
  }

  @Test(arguments: ConnectorPreset.allCases)
  func `a word turns back into its preset`(preset: ConnectorPreset) throws {
    #expect(try ConnectorPreset(word: preset.word) == preset)
  }

  @Test(arguments: ["", "Sync", "sync ", "service", "none"])
  func `an unknown word is refused carrying the word`(word: String) {
    #expect(throws: PresetError.unknownConnectorPreset(word)) {
      try ConnectorPreset(word: word)
    }
  }

  @Test(arguments: ConnectorPreset.allCases)
  func `a made connector remembers its preset's word`(preset: ConnectorPreset) throws {
    let connector = try Sample.connector(preset)

    #expect(connector.presetName?.rawValue == preset.word)
    #expect(ConnectorPreset(describing: connector) == preset)
    #expect(connector.badge == nil)
    #expect(!connector.isCrossedOut)
  }

  @Test(arguments: ConnectorPreset.allCases)
  func `a made connector saves no line colour`(preset: ConnectorPreset) throws {
    #expect(try Sample.connector(preset).line.color == nil)
  }

  @Test(arguments: ConnectorPreset.allCases)
  func `a restyled connector keeps its kind`(preset: ConnectorPreset) throws {
    var connector = try Sample.connector(preset)
    connector.line.width = 7
    connector.line.color = DiagramColor(red: 0.5, green: 0, blue: 0, opacity: 1)

    #expect(ConnectorPreset(describing: connector) == preset)
  }

  @Test(
    arguments: ConnectorPreset.allCases,
    ConnectorPreset.allCases,
  )
  func `apply rewrites the line and heads and keeps everything else`(
    original: ConnectorPreset,
    preset: ConnectorPreset,
  ) throws {
    var connector = try Sample.connector(original)
    BadgePreset.changed.apply(to: &connector)
    let before = connector

    preset.apply(to: &connector)

    let fresh = try Sample.connector(preset)
    #expect(connector.id == before.id)
    #expect(connector.from == before.from)
    #expect(connector.to == before.to)
    #expect(connector.label == before.label)
    #expect(connector.subtitle == before.subtitle)
    #expect(connector.badge == before.badge)
    #expect(connector.isCrossedOut == before.isCrossedOut)
    #expect(connector.line == fresh.line)
    #expect(connector.startHead == fresh.startHead)
    #expect(connector.endHead == fresh.endHead)
    #expect(ConnectorPreset(describing: connector) == preset)
  }

  @Test
  func `a connector with no remembered name describes as nothing`() throws {
    var connector = try Sample.connector(.sync)
    connector.presetName = nil

    #expect(ConnectorPreset(describing: connector) == nil)
  }

  @Test(arguments: ["not-a-preset", "service", "both"])
  func `a remembered name outside the list describes as nothing`(name: String) throws {
    var connector = try Sample.connector(.sync)
    connector.presetName = try PresetName(validating: name)

    #expect(ConnectorPreset(describing: connector) == nil)
  }
}
