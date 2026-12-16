import CoreDiagram
import Testing

/// A diagram that breaks the rules, and the one refusal it must give.
struct RuleCase: Sendable, CustomTestStringConvertible {
  let testDescription: String
  let makeDiagram: @Sendable () throws -> Diagram
  let makeExpectedError: @Sendable () throws -> DiagramError
}

struct DiagramValidatorTests {
  static let brokenCases: [RuleCase] = [
    RuleCase(testDescription: "an id used by two shapes") {
      try Sample.diagram(shapes: [Sample.shape("a"), Sample.shape("b"), Sample.shape("a")])
    } makeExpectedError: {
      try .duplicateIdentifier(Sample.identifier("a"))
    },
    RuleCase(testDescription: "an id used by a shape and a note") {
      try Sample.diagram(shapes: [Sample.shape("a")], notes: [Sample.note("a")])
    } makeExpectedError: {
      try .duplicateIdentifier(Sample.identifier("a"))
    },
    RuleCase(testDescription: "an id used by a connector and a note") {
      try Sample.diagram(
        shapes: [Sample.shape("a")],
        connectors: [Sample.connector("c", from: "a", to: "a")],
        notes: [Sample.note("c")],
      )
    } makeExpectedError: {
      try .duplicateIdentifier(Sample.identifier("c"))
    },
    RuleCase(testDescription: "a connector starting at a missing shape") {
      try Sample.diagram(
        shapes: [Sample.shape("a")],
        connectors: [Sample.connector("c", from: "ghost", to: "a")],
      )
    } makeExpectedError: {
      try .connectorEndNotFound(
        connector: Sample.identifier("c"),
        end: Sample.identifier("ghost"),
      )
    },
    RuleCase(testDescription: "a connector ending at a missing shape") {
      try Sample.diagram(
        shapes: [Sample.shape("a")],
        connectors: [Sample.connector("c", from: "a", to: "ghost")],
      )
    } makeExpectedError: {
      try .connectorEndNotFound(
        connector: Sample.identifier("c"),
        end: Sample.identifier("ghost"),
      )
    },
    RuleCase(testDescription: "a connector ending at a connector") {
      try Sample.diagram(
        shapes: [Sample.shape("a")],
        connectors: [
          Sample.connector("c", from: "a", to: "d"),
          Sample.connector("d", from: "a", to: "a"),
        ],
      )
    } makeExpectedError: {
      try .connectorEndNotAShape(
        connector: Sample.identifier("c"),
        end: Sample.identifier("d"),
      )
    },
    RuleCase(testDescription: "a connector starting at a note") {
      try Sample.diagram(
        shapes: [Sample.shape("a")],
        connectors: [Sample.connector("c", from: "n", to: "a")],
        notes: [Sample.note("n")],
      )
    } makeExpectedError: {
      try .connectorEndNotAShape(
        connector: Sample.identifier("c"),
        end: Sample.identifier("n"),
      )
    },
    RuleCase(testDescription: "a container that does not exist") {
      try Sample.diagram(shapes: [Sample.shape("a", container: "ghost")])
    } makeExpectedError: {
      try .containerNotFound(
        shape: Sample.identifier("a"),
        container: Sample.identifier("ghost"),
      )
    },
    RuleCase(testDescription: "a container that is a connector") {
      try Sample.diagram(
        shapes: [Sample.shape("a", container: "c"), Sample.shape("b")],
        connectors: [Sample.connector("c", from: "b", to: "b")],
      )
    } makeExpectedError: {
      try .containerNotFound(
        shape: Sample.identifier("a"),
        container: Sample.identifier("c"),
      )
    },
    RuleCase(testDescription: "a container that is a note") {
      try Sample.diagram(
        shapes: [Sample.shape("a", container: "n")],
        notes: [Sample.note("n")],
      )
    } makeExpectedError: {
      try .containerNotFound(
        shape: Sample.identifier("a"),
        container: Sample.identifier("n"),
      )
    },
    RuleCase(testDescription: "a container that is not a frame") {
      try Sample.diagram(shapes: [Sample.shape("a"), Sample.shape("b", container: "a")])
    } makeExpectedError: {
      try .containerNotAFrame(
        shape: Sample.identifier("b"),
        container: Sample.identifier("a"),
      )
    },
    RuleCase(testDescription: "a frame that is its own container") {
      try Sample.diagram(shapes: [Sample.shape("a", form: .frame, container: "a")])
    } makeExpectedError: {
      try .containerLoop(shape: Sample.identifier("a"))
    },
    RuleCase(testDescription: "two frames that contain each other") {
      try Sample.diagram(
        shapes: [
          Sample.shape("a", form: .frame, container: "b"),
          Sample.shape("b", form: .frame, container: "a"),
        ],
      )
    } makeExpectedError: {
      try .containerLoop(shape: Sample.identifier("a"))
    },
    RuleCase(testDescription: "a loop reached from a frame outside it") {
      try Sample.diagram(
        shapes: [
          Sample.shape("a", form: .frame, container: "b"),
          Sample.shape("b", form: .frame, container: "c"),
          Sample.shape("c", form: .frame, container: "b"),
        ],
      )
    } makeExpectedError: {
      try .containerLoop(shape: Sample.identifier("b"))
    },
    RuleCase(testDescription: "a note pinned to a missing item") {
      try Sample.diagram(
        shapes: [Sample.shape("a")],
        notes: [Sample.note("n", pinnedTo: "ghost")],
      )
    } makeExpectedError: {
      try .noteTargetNotFound(
        note: Sample.identifier("n"),
        target: Sample.identifier("ghost"),
      )
    },
    RuleCase(testDescription: "a note pinned to another note") {
      try Sample.diagram(notes: [Sample.note("n", pinnedTo: "m"), Sample.note("m")])
    } makeExpectedError: {
      try .noteTargetIsANote(
        note: Sample.identifier("n"),
        target: Sample.identifier("m"),
      )
    },
    RuleCase(testDescription: "a note pinned to itself") {
      try Sample.diagram(notes: [Sample.note("n", pinnedTo: "n")])
    } makeExpectedError: {
      try .noteTargetIsANote(
        note: Sample.identifier("n"),
        target: Sample.identifier("n"),
      )
    },
    RuleCase(testDescription: "a text-only shape with no title") {
      try Sample.diagram(shapes: [Sample.shape("a"), Sample.shape("b", form: .textOnly, title: "")])
    } makeExpectedError: {
      try .textOnlyShapeWithoutTitle(Sample.identifier("b"))
    },
    RuleCase(testDescription: "a text-only shape whose title is only spaces and line breaks") {
      try Sample.diagram(shapes: [Sample.shape("a", form: .textOnly, title: " \n\t ")])
    } makeExpectedError: {
      try .textOnlyShapeWithoutTitle(Sample.identifier("a"))
    },
  ]

  static let orderingCases: [RuleCase] = [
    RuleCase(testDescription: "a duplicate id before a missing connector end") {
      try Sample.diagram(
        shapes: [Sample.shape("a"), Sample.shape("a")],
        connectors: [Sample.connector("c", from: "a", to: "ghost")],
      )
    } makeExpectedError: {
      try .duplicateIdentifier(Sample.identifier("a"))
    },
    RuleCase(testDescription: "a missing connector end before a missing container") {
      try Sample.diagram(
        shapes: [Sample.shape("a", container: "ghost")],
        connectors: [Sample.connector("c", from: "a", to: "ghost")],
      )
    } makeExpectedError: {
      try .connectorEndNotFound(
        connector: Sample.identifier("c"),
        end: Sample.identifier("ghost"),
      )
    },
    RuleCase(testDescription: "a missing container before a missing note target") {
      try Sample.diagram(
        shapes: [Sample.shape("a", container: "ghost")],
        notes: [Sample.note("n", pinnedTo: "ghost")],
      )
    } makeExpectedError: {
      try .containerNotFound(
        shape: Sample.identifier("a"),
        container: Sample.identifier("ghost"),
      )
    },
    RuleCase(testDescription: "a missing note target before a text-only shape with no title") {
      try Sample.diagram(
        shapes: [Sample.shape("a", form: .textOnly, title: "")],
        notes: [Sample.note("n", pinnedTo: "ghost")],
      )
    } makeExpectedError: {
      try .noteTargetNotFound(
        note: Sample.identifier("n"),
        target: Sample.identifier("ghost"),
      )
    },
    RuleCase(testDescription: "a text-only shape with no title before a bad number") {
      var shape = try Sample.shape("a")
      shape.cornerRadius = -1

      return try Sample.diagram(shapes: [shape, Sample.shape("b", form: .textOnly, title: "")])
    } makeExpectedError: {
      try .textOnlyShapeWithoutTitle(Sample.identifier("b"))
    },
    RuleCase(testDescription: "an earlier shape before a later one breaking the same rule") {
      try Sample.diagram(
        shapes: [
          Sample.shape("a", container: "first-ghost"),
          Sample.shape("b", container: "second-ghost"),
        ],
      )
    } makeExpectedError: {
      try .containerNotFound(
        shape: Sample.identifier("a"),
        container: Sample.identifier("first-ghost"),
      )
    },
    RuleCase(testDescription: "a bad shape number before a bad connector number") {
      var shape = try Sample.shape("a")
      shape.cornerRadius = -1
      var connector = try Sample.connector("c", from: "a", to: "a")
      connector.line.width = -1

      return try Sample.diagram(shapes: [shape], connectors: [connector])
    } makeExpectedError: {
      try .numberOutOfRange(
        item: Sample.identifier("a"),
        field: .cornerRadius,
      )
    },
  ]

  @Test(arguments: brokenCases)
  func `each broken rule is refused with its own case and ids`(rule: RuleCase) throws {
    let expected = try rule.makeExpectedError()

    #expect(throws: expected) {
      try rule.makeDiagram()
    }
  }

  @Test(arguments: orderingCases)
  func `the first broken rule found is the one refused`(rule: RuleCase) throws {
    let expected = try rule.makeExpectedError()

    #expect(throws: expected) {
      try rule.makeDiagram()
    }
  }

  @Test
  func `a frame inside a frame is not a loop`() throws {
    let diagram = try Sample.diagram(
      shapes: [
        Sample.shape("inner", form: .frame, container: "outer"),
        Sample.shape("outer", form: .frame),
        Sample.shape("leaf", container: "inner"),
      ],
    )

    #expect(diagram.shapes.count == 3)
  }
}
