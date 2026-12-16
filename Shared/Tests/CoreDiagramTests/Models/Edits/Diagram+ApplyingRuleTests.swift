import CoreDiagram
import CoreGeometry
import Testing

/// Edits that can each be made but leave a diagram that breaks the diagram's own rules.
struct DiagramApplyingRuleTests {
  static let notFinite: [Double] = [
    .nan,
    .infinity,
    -.infinity,
  ]

  @Test(arguments: brokenResultCases)
  func `a result that breaks a rule is refused by the rule's own name`(rule: RuleCase) throws {
    let expected = try rule.makeExpectedError()

    #expect(throws: expected) {
      try rule.makeDiagram()
    }
  }

  @Test(arguments: notFinite + [0, 39.999, 2000.001, -40])
  func `a shape resized outside 40 to 2000 is refused`(side: Double) throws {
    let diagram = try EditSample.diagram()
    let api = try Sample.identifier("api")

    for size in [Size(width: side, height: 100), Size(width: 100, height: side)] {
      #expect(throws: DiagramError.numberOutOfRange(item: api, field: .size)) {
        try diagram.applying([.resize(api, to: size)])
      }
    }
  }

  @Test(arguments: notFinite)
  func `a shape or note moved to a point that is not finite is refused`(value: Double) throws {
    let diagram = try EditSample.diagram()

    for name in ["db", "note-3"] {
      let item = try Sample.identifier(name)

      for point in [Point(x: value, y: 0), Point(x: 0, y: value)] {
        let position = DiagramPosition(point: point, isPlacedByPerson: true)

        #expect(throws: DiagramError.numberOutOfRange(item: item, field: .position)) {
          try diagram.applying([.move(item, to: position)])
        }
      }
    }
  }

  @Test(arguments: notFinite + [-0.5])
  func `an added shape with a bad corner radius is refused`(radius: Double) throws {
    let diagram = try EditSample.diagram()
    var shape = try Sample.shape("cache")
    shape.cornerRadius = radius

    #expect(throws: DiagramError.numberOutOfRange(item: shape.id, field: .cornerRadius)) {
      try diagram.applying([.addShape(shape)])
    }
  }

  @Test(arguments: notFinite + [-0.5, 1.5])
  func `a changed connector with a bad colour is refused`(value: Double) throws {
    let diagram = try EditSample.diagram()
    var connector = try Sample.connector("api--db", from: "api", to: "db")
    connector.line.color = DiagramColor(
      red: value,
      green: 0,
      blue: 0,
      opacity: 1,
    )

    #expect(throws: DiagramError.numberOutOfRange(item: connector.id, field: .lineColor)) {
      try diagram.applying([.changeConnector(connector)])
    }
  }
}

extension DiagramApplyingRuleTests {
  static let brokenResultCases: [RuleCase] = [
    RuleCase(testDescription: "a frame changed into a rectangle while shapes sit inside it") {
      try EditSample.diagram().applying([.changeShape(Sample.shape("system"))])
    } makeExpectedError: {
      try .containerNotAFrame(
        shape: Sample.identifier("web"),
        container: Sample.identifier("system"),
      )
    },
    RuleCase(testDescription: "a shape changed to sit inside a shape that is not a frame") {
      try EditSample.diagram().applying([.changeShape(Sample.shape("api", container: "db"))])
    } makeExpectedError: {
      try .containerNotAFrame(
        shape: Sample.identifier("api"),
        container: Sample.identifier("db"),
      )
    },
    RuleCase(testDescription: "two frames changed to sit inside each other") {
      try EditSample.diagram().applying([
        .addShape(Sample.shape("region", form: .frame)),
        .changeShape(Sample.shape("system", form: .frame, container: "region")),
        .changeShape(Sample.shape("region", form: .frame, container: "system")),
      ])
    } makeExpectedError: {
      try .containerLoop(shape: Sample.identifier("system"))
    },
    RuleCase(testDescription: "a frame added inside itself") {
      try EditSample.diagram().applying([
        .addShape(Sample.shape("region", form: .frame, container: "region")),
      ])
    } makeExpectedError: {
      try .containerLoop(shape: Sample.identifier("region"))
    },
    RuleCase(testDescription: "a connector added to a note") {
      try EditSample.diagram().applying([
        .addConnector(Sample.connector("web--note", from: "web", to: "note-3")),
      ])
    } makeExpectedError: {
      try .connectorEndNotAShape(
        connector: Sample.identifier("web--note"),
        end: Sample.identifier("note-3"),
      )
    },
    RuleCase(testDescription: "a note changed to pin to a note") {
      try EditSample.diagram().applying([.changeNote(Sample.note("note-3", pinnedTo: "note-1"))])
    } makeExpectedError: {
      try .noteTargetIsANote(
        note: Sample.identifier("note-3"),
        target: Sample.identifier("note-1"),
      )
    },
    RuleCase(testDescription: "a note added pinned to itself") {
      try EditSample.diagram().applying([.addNote(Sample.note("note-4", pinnedTo: "note-4"))])
    } makeExpectedError: {
      try .noteTargetIsANote(
        note: Sample.identifier("note-4"),
        target: Sample.identifier("note-4"),
      )
    },
    RuleCase(testDescription: "a shape changed to text only with no title") {
      try EditSample.diagram().applying([
        .changeShape(Sample.shape("db", form: .textOnly, title: " ")),
      ])
    } makeExpectedError: {
      try .textOnlyShapeWithoutTitle(Sample.identifier("db"))
    },
  ]
}
