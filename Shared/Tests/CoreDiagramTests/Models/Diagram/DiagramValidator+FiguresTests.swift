import CoreDiagram
import CoreGeometry
import Testing

/// A figure stands alone and keeps its text and size within bounds; every way of breaking that
/// is refused with its own case and ids.
struct DiagramValidatorFiguresTests {
  static let brokenCases: [RuleCase] = [
    RuleCase(testDescription: "an empty source") {
      try FigureSample.diagram(figures: [FigureSample.figure("f", source: "")])
    } makeExpectedError: {
      try .figureSourceBlank(Sample.identifier("f"))
    },
    RuleCase(testDescription: "a source of only spaces and line breaks") {
      try FigureSample.diagram(figures: [FigureSample.figure("f", source: " \n\t ")])
    } makeExpectedError: {
      try .figureSourceBlank(Sample.identifier("f"))
    },
    RuleCase(testDescription: "a source one character over the limit") {
      let source = String(repeating: "a", count: Diagram.maximumFigureSourceLength + 1)
      return try FigureSample.diagram(figures: [FigureSample.figure("f", source: source)])
    } makeExpectedError: {
      try .figureSourceTooLong(Sample.identifier("f"))
    },
    RuleCase(testDescription: "a source of one character carrying 30,000 combining marks") {
      let source = "a" + String(repeating: "\u{301}", count: 30000)
      return try FigureSample.diagram(figures: [FigureSample.figure("f", source: source)])
    } makeExpectedError: {
      try .figureSourceTooLong(Sample.identifier("f"))
    },
    RuleCase(testDescription: "a title of one character carrying 30,000 combining marks") {
      let title = "t" + String(repeating: "\u{301}", count: 30000)
      return try FigureSample.diagram(figures: [FigureSample.figure("f", title: title)])
    } makeExpectedError: {
      try .figureTitleTooLong(Sample.identifier("f"))
    },
    RuleCase(testDescription: "a title of 61 emoji, 122 UTF-16 units") {
      let title = String(repeating: "😀", count: 61)
      return try FigureSample.diagram(figures: [FigureSample.figure("f", title: title)])
    } makeExpectedError: {
      try .figureTitleTooLong(Sample.identifier("f"))
    },
    RuleCase(testDescription: "one figure over the most a diagram may have") {
      let figures = try (0 ... Diagram.maximumFigureCount).map { index in
        try FigureSample.figure("f\(index)")
      }
      return try FigureSample.diagram(figures: figures)
    } makeExpectedError: {
      .tooManyFigures(count: Diagram.maximumFigureCount + 1)
    },
    RuleCase(testDescription: "a title one character over the limit") {
      let title = String(repeating: "t", count: Diagram.maximumFigureTitleLength + 1)
      return try FigureSample.diagram(figures: [FigureSample.figure("f", title: title)])
    } makeExpectedError: {
      try .figureTitleTooLong(Sample.identifier("f"))
    },
    RuleCase(testDescription: "an id used by two figures") {
      try FigureSample.diagram(figures: [FigureSample.figure("f"), FigureSample.figure("f")])
    } makeExpectedError: {
      try .duplicateIdentifier(Sample.identifier("f"))
    },
    RuleCase(testDescription: "an id used by a shape and a figure") {
      try FigureSample.diagram(figures: [FigureSample.figure("db")])
    } makeExpectedError: {
      try .duplicateIdentifier(Sample.identifier("db"))
    },
    RuleCase(testDescription: "an id used by a connector and a figure") {
      try FigureSample.diagram(figures: [FigureSample.figure("web--api")])
    } makeExpectedError: {
      try .duplicateIdentifier(Sample.identifier("web--api"))
    },
    RuleCase(testDescription: "an id used by a note and a figure") {
      try FigureSample.diagram(figures: [FigureSample.figure("note-3")])
    } makeExpectedError: {
      try .duplicateIdentifier(Sample.identifier("note-3"))
    },
    RuleCase(testDescription: "a connector starting at a figure") {
      try Diagram(
        title: "T",
        direction: .down,
        shapes: [Sample.shape("a")],
        connectors: [Sample.connector("c", from: "f", to: "a")],
        notes: [],
        figures: [FigureSample.figure("f")],
      )
    } makeExpectedError: {
      try .connectorEndNotAShape(connector: Sample.identifier("c"), end: Sample.identifier("f"))
    },
    RuleCase(testDescription: "a connector ending at a figure") {
      try Diagram(
        title: "T",
        direction: .down,
        shapes: [Sample.shape("a")],
        connectors: [Sample.connector("c", from: "a", to: "f")],
        notes: [],
        figures: [FigureSample.figure("f")],
      )
    } makeExpectedError: {
      try .connectorEndNotAShape(connector: Sample.identifier("c"), end: Sample.identifier("f"))
    },
    RuleCase(testDescription: "a note pinned to a figure") {
      try Diagram(
        title: "T",
        direction: .down,
        shapes: [],
        connectors: [],
        notes: [Sample.note("n", pinnedTo: "f")],
        figures: [FigureSample.figure("f")],
      )
    } makeExpectedError: {
      try .noteTargetIsAFigure(note: Sample.identifier("n"), target: Sample.identifier("f"))
    },
    RuleCase(testDescription: "a shape whose container is a figure") {
      try Diagram(
        title: "T",
        direction: .down,
        shapes: [Sample.shape("a", container: "f")],
        connectors: [],
        notes: [],
        figures: [FigureSample.figure("f")],
      )
    } makeExpectedError: {
      try .containerNotFound(shape: Sample.identifier("a"), container: Sample.identifier("f"))
    },
    RuleCase(testDescription: "a position that is not finite") {
      let position = EditSample.position(x: .nan, y: 0)
      return try FigureSample.diagram(figures: [FigureSample.figure("f", position: position)])
    } makeExpectedError: {
      try .numberOutOfRange(item: Sample.identifier("f"), field: .position)
    },
    RuleCase(testDescription: "a blank source before a bad number") {
      try FigureSample.diagram(
        figures: [
          FigureSample.figure("f", size: Size(width: 0, height: 0)),
          FigureSample.figure("g", source: ""),
        ],
      )
    } makeExpectedError: {
      try .figureSourceBlank(Sample.identifier("g"))
    },
    RuleCase(testDescription: "a text-only shape with no title before a blank source") {
      try Diagram(
        title: "T",
        direction: .down,
        shapes: [Sample.shape("a", form: .textOnly, title: "")],
        connectors: [],
        notes: [],
        figures: [FigureSample.figure("f", source: "")],
      )
    } makeExpectedError: {
      try .textOnlyShapeWithoutTitle(Sample.identifier("a"))
    },
  ]

  static let brokenSides: [Double] = [
    0,
    -10,
    .nan,
    .infinity,
    -.infinity,
    Diagram.minimumShapeSide.nextDown,
    Diagram.maximumShapeSide.nextUp,
  ]

  static let edgeSides: [Double] = [
    Diagram.minimumShapeSide,
    Diagram.maximumShapeSide,
  ]

  @Test
  func `a diagram with figures keeps them in order`() throws {
    let diagram = try FigureSample.diagram()

    #expect(try diagram.figures == FigureSample.figures())
  }

  @Test(arguments: brokenCases)
  func `each broken figure rule is refused with its own case and ids`(rule: RuleCase) throws {
    let expected = try rule.makeExpectedError()

    #expect(throws: expected) {
      try rule.makeDiagram()
    }
  }

  @Test(arguments: brokenSides, [true, false])
  func `a side out of range is refused as a size number`(
    side: Double,
    isWidth: Bool,
  ) throws {
    let size = isWidth ? Size(width: side, height: 100) : Size(width: 100, height: side)
    let figure = try FigureSample.figure("f", size: size)

    #expect(throws: DiagramError.numberOutOfRange(item: figure.id, field: .size)) {
      try FigureSample.diagram(figures: [figure])
    }
  }

  @Test(arguments: edgeSides)
  func `a side right at a limit is kept`(side: Double) throws {
    let figure = try FigureSample.figure("f", size: Size(width: side, height: side))

    let diagram = try FigureSample.diagram(figures: [figure])

    #expect(diagram.figures == [figure])
  }

  @Test
  func `a source and a title right at their limits are kept`() throws {
    let figure = try FigureSample.figure(
      "f",
      title: String(repeating: "t", count: Diagram.maximumFigureTitleLength),
      source: String(repeating: "a", count: Diagram.maximumFigureSourceLength),
    )

    let diagram = try FigureSample.diagram(figures: [figure])

    #expect(Diagram.maximumFigureSourceLength == 20000)
    #expect(Diagram.maximumFigureTitleLength == 120)
    #expect(diagram.figures == [figure])
  }

  @Test
  func `a diagram with the most figures it may have is kept`() throws {
    let figures = try (1 ... Diagram.maximumFigureCount).map { index in
      try FigureSample.figure("f\(index)")
    }

    let diagram = try FigureSample.diagram(figures: figures)

    #expect(Diagram.maximumFigureCount == 100)
    #expect(diagram.figures.count == 100)
  }

  @Test
  func `lengths are counted in UTF-16 units, not bytes`() throws {
    let figure = try FigureSample.figure(
      "f",
      title: String(repeating: "é", count: Diagram.maximumFigureTitleLength - 2) + "😀",
      source: String(repeating: "日", count: Diagram.maximumFigureSourceLength),
    )

    let diagram = try FigureSample.diagram(figures: [figure])

    #expect(diagram.figures == [figure])
  }
}
