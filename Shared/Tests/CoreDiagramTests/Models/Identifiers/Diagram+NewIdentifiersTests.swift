import CoreDiagram
import Testing

/// A title and the id a new shape with it gets in an empty diagram.
struct SlugCase: Sendable, CustomTestStringConvertible {
  let testDescription: String
  let title: String
  let expected: String
}

struct DiagramNewIdentifiersTests {
  static let slugCases: [SlugCase] = [
    SlugCase(testDescription: "words", title: "Orders DB", expected: "orders-db"),
    SlugCase(testDescription: "an empty title", title: "", expected: "shape"),
    SlugCase(testDescription: "only symbols", title: " !?--__ ", expected: "shape"),
    SlugCase(testDescription: "only non-ASCII", title: "日本語", expected: "shape"),
    SlugCase(
      testDescription: "runs of symbols",
      title: "--Web  /  API__v2--",
      expected: "web-api-v2",
    ),
    SlugCase(testDescription: "accented letters", title: "Café Ünïcode", expected: "caf-n-code"),
    SlugCase(testDescription: "the Kelvin sign", title: "\u{212A}elvin", expected: "elvin"),
    SlugCase(testDescription: "full-width digits", title: "１２３ Box", expected: "box"),
    SlugCase(testDescription: "digits first", title: "2FA Service", expected: "2fa-service"),
    SlugCase(
      testDescription: "200 characters",
      title: String(repeating: "a", count: 200),
      expected: String(repeating: "a", count: 48),
    ),
    SlugCase(
      testDescription: "a cut that ends on a hyphen",
      title: String(repeating: "a", count: 47) + " b",
      expected: String(repeating: "a", count: 47),
    ),
  ]

  @Test(arguments: slugCases)
  func `a new shape id is a readable slug of its title`(slug: SlugCase) {
    let diagram = Diagram(
      title: "Empty",
      direction: .down,
    )

    let identifier = diagram.newShapeIdentifier(titled: slug.title)

    #expect(identifier.rawValue == slug.expected)
  }

  @Test
  func `a taken shape id gets the first free number from 2`() throws {
    let diagram = try Sample.diagram(shapes: [Sample.shape("orders-db")])

    #expect(diagram.newShapeIdentifier(titled: "Orders DB").rawValue == "orders-db-2")
  }

  @Test
  func `the eleventh shape of a name gets 11`() throws {
    let names = ["orders-db"] + (2 ... 10).map { number in
      "orders-db-\(number)"
    }
    let diagram = try Sample.diagram(shapes: names.map { name in
      try Sample.shape(name)
    })

    #expect(diagram.newShapeIdentifier(titled: "Orders DB").rawValue == "orders-db-11")
  }

  @Test
  func `an id is free only if no shape, connector or note has it`() throws {
    let diagram = try EditSample.diagram()

    #expect(diagram.newShapeIdentifier(titled: "Note 1").rawValue == "note-1-2")
    #expect(diagram.newShapeIdentifier(titled: "Web API").rawValue == "web-api")
    #expect(diagram.newShapeIdentifier(titled: "API").rawValue == "api-2")
  }

  @Test
  func `a titleless shape gets shape and then shape-2`() throws {
    let diagram = try Sample.diagram(shapes: [Sample.shape("shape")])

    #expect(diagram.newShapeIdentifier(titled: "").rawValue == "shape-2")
  }

  @Test(
    arguments: [
      (2, String(repeating: "a", count: 46) + "-2"),
      (11, String(repeating: "a", count: 45) + "-11"),
    ],
  )
  func `a numbered long id is cut to fit 48 with its number`(
    count: Int,
    expected: String,
  ) throws {
    let numbered = (2 ..< count).map { number in
      let suffix = "-\(number)"
      return String(repeating: "a", count: 48 - suffix.count) + suffix
    }
    let names = [String(repeating: "a", count: 48)] + numbered
    let diagram = try Sample.diagram(shapes: names.map { name in
      try Sample.shape(name)
    })

    let identifier = diagram.newShapeIdentifier(titled: String(repeating: "A", count: 200))

    #expect(identifier.rawValue == expected)
    #expect(ItemIdentifier.isWellFormed(identifier.rawValue))
  }

  @Test
  func `a connector id joins its ends with two hyphens`() throws {
    let diagram = try EditSample.diagram()

    let identifier = try diagram.newConnectorIdentifier(
      from: Sample.identifier("web"),
      to: Sample.identifier("db"),
    )

    #expect(identifier.rawValue == "web--db")
  }

  @Test
  func `a taken connector id gets the first free number from 2`() throws {
    let diagram = try EditSample.diagram().applying([
      .addConnector(Sample.connector("web--api-2", from: "web", to: "api")),
    ])

    let identifier = try diagram.newConnectorIdentifier(
      from: Sample.identifier("web"),
      to: Sample.identifier("api"),
    )

    #expect(identifier.rawValue == "web--api-3")
  }

  @Test
  func `a connector between two 48-character ids is cut to fit`() throws {
    let from = String(repeating: "a", count: 48)
    let to = String(repeating: "b", count: 48)
    let diagram = try Sample.diagram(shapes: [Sample.shape(from), Sample.shape(to)])

    let identifier = try diagram.newConnectorIdentifier(
      from: Sample.identifier(from),
      to: Sample.identifier(to),
    )

    #expect(identifier.rawValue == String(repeating: "a", count: 46) + "-2")
  }

  @Test
  func `a connector id cut inside its two hyphens drops them`() throws {
    let from = String(repeating: "a", count: 47)
    let diagram = Diagram(
      title: "Empty",
      direction: .down,
    )

    let identifier = try diagram.newConnectorIdentifier(
      from: Sample.identifier(from),
      to: Sample.identifier("b"),
    )

    #expect(identifier.rawValue == from)
  }

  @Test
  func `a connector id cut inside its far end keeps what fits`() throws {
    let from = String(repeating: "a", count: 30)
    let to = String(repeating: "b", count: 30)
    let diagram = try Sample.diagram(shapes: [Sample.shape(from), Sample.shape(to)])

    let identifier = try diagram.newConnectorIdentifier(
      from: Sample.identifier(from),
      to: Sample.identifier(to),
    )

    #expect(identifier.rawValue == from + "--" + String(repeating: "b", count: 16))
  }

  @Test(
    arguments: [
      ([], "note-1"),
      (["note-1"], "note-2"),
      (["note-1", "note-3"], "note-2"),
      (["note-2", "note-3"], "note-1"),
      (["note-1", "note-2", "note-3"], "note-4"),
    ],
  )
  func `a new note id is the first free numbered note`(
    taken: [String],
    expected: String,
  ) throws {
    let diagram = try Sample.diagram(notes: taken.map { name in
      try Sample.note(name)
    })

    #expect(diagram.newNoteIdentifier().rawValue == expected)
  }

  @Test
  func `a note id taken by a shape is not free`() throws {
    let diagram = try Sample.diagram(shapes: [Sample.shape("note-1")])

    #expect(diagram.newNoteIdentifier().rawValue == "note-2")
  }
}
