import CoreDiagram
import DiagramFiles
import Foundation
import Testing

struct DiagramFileFiguresTests {
  static let refusals: [Refusal] = [
    Refusal(
      testDescription: "figures that are not a list",
      data: FigureFileSample.fileText(figures: "{}"),
    ) {
      .malformed("figures")
    },
    Refusal(
      testDescription: "an unknown key in a figure",
      data: FigureFileSample
        .fileText(figures: "[" + FigureFileSample.figureText(#","colour":"red""#) + "]"),
    ) {
      .unknownField("figures[0].colour")
    },
    Refusal(
      testDescription: "an unknown key in a figure's size",
      data: FigureFileSample
        .fileText(figures: "[" + FigureFileSample.figureText().replacingOccurrences(
          of: #""height":80"#,
          with: #""height":80,"depth":1"#,
        ) + "]"),
    ) {
      .unknownField("figures[0].size.depth")
    },
    Refusal(
      testDescription: "a figure with no source",
      data: FigureFileSample
        .fileText(figures: "[" + FigureFileSample.figureText().replacingOccurrences(
          of: #""source":"graph TD","#,
          with: "",
        ) + "]"),
    ) {
      .malformed("figures[0].source")
    },
    Refusal(
      testDescription: "a figure with no notation",
      data: FigureFileSample
        .fileText(figures: "[" + FigureFileSample.figureText().replacingOccurrences(
          of: #""notation":"mermaid","#,
          with: "",
        ) + "]"),
    ) {
      .malformed("figures[0].notation")
    },
    Refusal(
      testDescription: "a figure with no size",
      data: FigureFileSample
        .fileText(figures: "[" + FigureFileSample.figureText().replacingOccurrences(
          of: #","size":{"width":100,"height":80}"#,
          with: "",
        ) + "]"),
    ) {
      .malformed("figures[0].size")
    },
    Refusal(
      testDescription: "a size that is text",
      data: FigureFileSample
        .fileText(figures: "[" + FigureFileSample.figureText().replacingOccurrences(
          of: #"{"width":100,"height":80}"#,
          with: #""big""#,
        ) + "]"),
    ) {
      .malformed("figures[0].size")
    },
    Refusal(
      testDescription: "a width that is text",
      data: FigureFileSample
        .fileText(figures: "[" + FigureFileSample.figureText().replacingOccurrences(
          of: #""width":100"#,
          with: #""width":"100""#,
        ) + "]"),
    ) {
      .malformed("figures[0].size.width")
    },
    Refusal(
      testDescription: "a title that is a number",
      data: FigureFileSample
        .fileText(figures: "[" + FigureFileSample.figureText(#","title":7"#) + "]"),
    ) {
      .malformed("figures[0].title")
    },
    Refusal(
      testDescription: "a position with no person flag",
      data: FigureFileSample.fileText(
        figures: "[" + FigureFileSample.figureText(#","position":{"x":1,"y":2}"#) + "]",
      ),
    ) {
      .malformed("figures[0].position.placedByPerson")
    },
    Refusal(
      testDescription: "a bad notation",
      data: FigureFileSample
        .fileText(figures: "[" + FigureFileSample.figureText().replacingOccurrences(
          of: #""mermaid""#,
          with: #""Mermaid""#,
        ) + "]"),
    ) {
      .malformed("figures[0].notation")
    },
    Refusal(
      testDescription: "a blank source",
      data: FigureFileSample
        .fileText(figures: "[" + FigureFileSample.figureText().replacingOccurrences(
          of: #""graph TD""#,
          with: #"" ""#,
        ) + "]"),
    ) {
      try .invalidDiagram(.figureSourceBlank(Sample.identifier("f")))
    },
    Refusal(
      testDescription: "a figure whose id a shape has",
      data: FigureFileSample.fileText(
        figures: "[" + FigureFileSample.figureText(id: "a") + "]",
        shapes: [Sample.shapeText()],
      ),
    ) {
      try .invalidDiagram(.duplicateIdentifier(Sample.identifier("a")))
    },
  ]

  @Test
  func `a diagram with figures reads back as the same diagram`() throws {
    let diagram = try FigureFileSample.rich()

    #expect(try Sample.roundTrip(diagram) == diagram)
  }

  @Test
  func `saved figure bytes read and saved again are the same bytes`() throws {
    let bytes = try DiagramFile.encode(FigureFileSample.rich())

    let again = try DiagramFile.encode(DiagramFile.decode(bytes))

    #expect(again == bytes)
  }

  @Test
  func `a diagram with no figures writes no figures key`() throws {
    let text = try Sample.text(of: Sample.rich())

    #expect(!text.contains("\"figures\""))
  }

  @Test
  func `a file with no figures key reads as a diagram with no figures`() throws {
    let diagram = try DiagramFile.decode(Sample.fileText(shapes: [Sample.shapeText()]))

    #expect(diagram.figures.isEmpty)
    #expect(diagram.shapes.count == 1)
  }

  @Test
  func `an empty figures list written out reads the same as one left out`() throws {
    let plain = Sample.fileText(shapes: [Sample.shapeText()])
    let withEmpty = Sample.fileText(shapes: [Sample.shapeText()], extra: #","figures":[]"#)

    #expect(try DiagramFile.decode(withEmpty) == DiagramFile.decode(plain))
  }

  @Test
  func `the figures are spelled exactly, with an empty title and no place left out`() throws {
    let text = try Sample.text(of: FigureFileSample.diagram(figures: FigureFileSample.figures()))

    #expect(text.contains(Self.golden))
  }

  @Test(arguments: refusals)
  func `a figure that is not fully understood is refused with its named reason`(
    refusal: Refusal,
  ) throws {
    let expected = try refusal.makeExpectedError()

    #expect(throws: expected) {
      try DiagramFile.decode(refusal.data)
    }
  }

  @Test
  func `the sample figure text itself is accepted`() throws {
    let data = FigureFileSample.fileText(figures: "[" + FigureFileSample.figureText() + "]")

    let diagram = try DiagramFile.decode(data)

    #expect(diagram.figures.map(\.id.rawValue) == ["f"])
    #expect(diagram.figures.first?.title == "")
    #expect(diagram.figures.first?.position == nil)
  }

  static let golden = """
    "figures" : [
      {
        "id" : "flow",
        "notation" : "mermaid",
        "position" : {
          "placedByPerson" : true,
          "x" : 10,
          "y" : 20
        },
        "size" : {
          "height" : 240,
          "width" : 320
        },
        "source" : "graph TD\\n  a --> b",
        "title" : "Flow"
      },
      {
        "id" : "mermaid-1",
        "notation" : "mermaid",
        "size" : {
          "height" : 100,
          "width" : 200.5
        },
        "source" : "sequenceDiagram"
      }
    ],
  """
}
