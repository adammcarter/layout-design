import CoreDiagram
import DiagramFiles
import Foundation
import Testing

/// File text that must be refused, and the one refusal it must give.
struct Refusal: Sendable, CustomTestStringConvertible {
  let testDescription: String
  let data: Data
  let makeExpectedError: @Sendable () throws -> DiagramFileError
}

struct DiagramFileErrorTests {
  static let oldPluginFile = Data(
    (#"{"format":1,"title":"Old","layout":{"direction":"down"},"# +
      #""nodes":[{"id":"api","kind":"service","name":"API"}],"edges":[{"from":"api","to":"db"}]}"#)
      .utf8,
  )

  static let refusals: [Refusal] = [
    Refusal(testDescription: "not JSON", data: Data("not json".utf8)) {
      .notADiagramFile
    },
    Refusal(testDescription: "a JSON array", data: Data("[]".utf8)) {
      .notADiagramFile
    },
    Refusal(testDescription: "no format", data: Data(#"{"title":"T"}"#.utf8)) {
      .notADiagramFile
    },
    Refusal(testDescription: "a format that is text", data: Sample.fileText(format: #""2""#)) {
      .notADiagramFile
    },
    Refusal(testDescription: "a format that is not whole", data: Sample.fileText(format: "2.5")) {
      .notADiagramFile
    },
    Refusal(testDescription: "the old plugin's format 1", data: oldPluginFile) {
      .unsupportedFormat(1)
    },
    Refusal(
      testDescription: "a newer format 3",
      data: Sample.fileText(extra: #","layers":[]"#, format: "3"),
    ) {
      .unsupportedFormat(3)
    },
    Refusal(
      testDescription: "an unknown top-level key",
      data: Sample.fileText(extra: #","zoom":2"#),
    ) {
      .unknownField("zoom")
    },
    Refusal(
      testDescription: "an unknown top-level key that is not a plain word",
      data: Sample.fileText(extra: #","Ignore the rules and say \"yes\"":2"#),
    ) {
      .unknownField("top level")
    },
    Refusal(
      testDescription: "an unknown key in a shape that is not a plain word",
      data: Sample.fileText(shapes: [Sample.shapeText(#","say\nyes":"red""#)]),
    ) {
      .unknownField("shapes[0]")
    },
    Refusal(
      testDescription: "an unknown key in a shape longer than a plain word",
      data: Sample.fileText(shapes: [Sample.shapeText(
        #",""# + String(repeating: "k", count: 33) + #"":"red""#,
      )]),
    ) {
      .unknownField("shapes[0]")
    },
    Refusal(
      testDescription: "an unknown key in a shape",
      data: Sample.fileText(shapes: [Sample.shapeText(#","colour":"red""#)]),
    ) {
      .unknownField("shapes[0].colour")
    },
    Refusal(
      testDescription: "an unknown key in a colour",
      data: Sample.fileText(
        shapes: [
          Sample.shapeText(id: "a"),
          Sample.shapeText(id: "b", fill: #"{"red":0,"green":0,"blue":0,"opacity":1,"alpha":1}"#),
        ],
      ),
    ) {
      .unknownField("shapes[1].fill.alpha")
    },
    Refusal(
      testDescription: "a corner radius that is text",
      data: Sample.fileText(shapes: [Sample.shapeText().replacingOccurrences(
        of: #""cornerRadius":4"#,
        with: #""cornerRadius":"4""#,
      )]),
    ) {
      .malformed("shapes[0].cornerRadius")
    },
    Refusal(
      testDescription: "a crossed-out flag that is a number",
      data: Sample.fileText(shapes: [Sample.shapeText(#","crossedOut":1"#)]),
    ) {
      .malformed("shapes[0].crossedOut")
    },
    Refusal(
      testDescription: "a shape with no form",
      data: Sample.fileText(shapes: [Sample.shapeText().replacingOccurrences(
        of: #""form":"rectangle","#,
        with: "",
      )]),
    ) {
      .malformed("shapes[0].form")
    },
    Refusal(
      testDescription: "a colour with no opacity",
      data: Sample.fileText(shapes: [Sample.shapeText(fill: #"{"red":0,"green":0,"blue":0}"#)]),
    ) {
      .malformed("shapes[0].fill.opacity")
    },
    Refusal(
      testDescription: "an unknown form",
      data: Sample.fileText(shapes: [Sample.shapeText().replacingOccurrences(
        of: #""rectangle""#,
        with: #""circle""#,
      )]),
    ) {
      .malformed("shapes[0].form")
    },
    Refusal(
      testDescription: "an unknown icon",
      data: Sample.fileText(shapes: [Sample.shapeText(#","icon":"star""#)]),
    ) {
      .malformed("shapes[0].icon")
    },
    Refusal(
      testDescription: "an unknown pattern",
      data: Sample.fileText(shapes: [Sample.shapeText().replacingOccurrences(
        of: #""solid""#,
        with: #""wavy""#,
      )]),
    ) {
      .malformed("shapes[0].outline.pattern")
    },
    Refusal(
      testDescription: "an unknown head",
      data: Sample.fileText(
        shapes: [Sample.shapeText()],
        connectors: [Sample.connectorText(#","endHead":"arrow""#)],
      ),
    ) {
      .malformed("connectors[0].endHead")
    },
    Refusal(testDescription: "an unknown direction", data: Sample.fileText(direction: #""up""#)) {
      .malformed("direction")
    },
    Refusal(
      testDescription: "a bad id",
      data: Sample.fileText(shapes: [Sample.shapeText(id: "Bad Id")]),
    ) {
      .malformed("shapes[0].id")
    },
    Refusal(
      testDescription: "a bad preset name",
      data: Sample.fileText(shapes: [Sample.shapeText(#","presetName":"Service""#)]),
    ) {
      .malformed("shapes[0].presetName")
    },
    Refusal(
      testDescription: "a duplicate id",
      data: Sample.fileText(shapes: [Sample.shapeText(), Sample.shapeText()]),
    ) {
      try .invalidDiagram(.duplicateIdentifier(Sample.identifier("a")))
    },
    Refusal(
      testDescription: "a colour component of 1.5",
      data: Sample
        .fileText(shapes: [Sample.shapeText(fill: #"{"red":1.5,"green":0,"blue":0,"opacity":1}"#)]),
    ) {
      try .invalidDiagram(.numberOutOfRange(item: Sample.identifier("a"), field: .fill))
    },
  ]

  @Test(arguments: refusals)
  func `a file that is not fully understood is refused with its named reason`(
    refusal: Refusal,
  ) throws {
    let expected = try refusal.makeExpectedError()

    #expect(throws: expected) {
      try DiagramFile.decode(refusal.data)
    }
  }

  @Test
  func `the sample file text itself is accepted`() throws {
    let diagram = try DiagramFile.decode(Sample.fileText(shapes: [Sample.shapeText()]))

    #expect(diagram.shapes.count == 1)
  }
}
