import CoreDiagram
import CorePresets
import Testing

struct ConnectorEndsTests {
  @Test(arguments: ConnectorEnds.allCases)
  func `a word turns back into its ends`(ends: ConnectorEnds) throws {
    #expect(try ConnectorEnds(word: ends.word) == ends)
  }

  @Test
  func `the case with no heads is spelled none`() throws {
    #expect(ConnectorEnds.neither.word == "none")
    #expect(try ConnectorEnds(word: "none") == .neither)
  }

  @Test(arguments: ["", "neither", "End", "start", "both "])
  func `an unknown word is refused carrying the word`(word: String) {
    #expect(throws: PresetError.unknownConnectorEnds(word)) {
      try ConnectorEnds(word: word)
    }
  }

  @Test(
    arguments: ConnectorPreset.allCases,
    ConnectorEnds.allCases,
  )
  func `applied ends read back as the same ends`(
    preset: ConnectorPreset,
    ends: ConnectorEnds,
  ) throws {
    var connector = try Sample.connector(preset)

    ends.apply(to: &connector)

    #expect(ConnectorEnds(describing: connector) == ends)
    #expect(ConnectorPreset(describing: connector) == preset)
  }

  @Test(arguments: ConnectorEnds.allCases)
  func `the head style already on the connector is kept`(ends: ConnectorEnds) throws {
    var connector = try Sample.connector(.depends)
    let style = try #require(connector.endHead)

    ends.apply(to: &connector)

    for head in [connector.startHead, connector.endHead] {
      #expect(head == nil || head == style)
    }
  }

  @Test
  func `a start head alone gives its style to both ends`() throws {
    var connector = try Sample.connector(.sync)
    connector.endHead = nil
    connector.startHead = .open

    ConnectorEnds.both.apply(to: &connector)

    #expect(connector.startHead == .open)
    #expect(connector.endHead == .open)
  }

  @Test
  func `with no heads at all a filled head is used`() throws {
    var connector = try Sample.connector(.depends)
    ConnectorEnds.neither.apply(to: &connector)

    ConnectorEnds.end.apply(to: &connector)

    #expect(connector.startHead == nil)
    #expect(connector.endHead == .filled)
  }

  @Test
  func `a start head alone describes as no ends word`() throws {
    var connector = try Sample.connector(.sync)
    connector.endHead = nil
    connector.startHead = .filled

    #expect(ConnectorEnds(describing: connector) == nil)
  }
}
