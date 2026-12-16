import CoreDiagram
import Testing

struct FigureNotationTests {
  @Test(arguments: ["sketch", "a", "flow-chart", "v2", String(repeating: "n", count: 48)])
  func `a well-formed notation keeps its text`(text: String) throws {
    let notation = try FigureNotation(validating: text)

    #expect(notation.rawValue == text)
    #expect(notation.description == text)
  }

  @Test(arguments: [
    "",
    "Sketch",
    "-sketch",
    "flow chart",
    "née",
    String(repeating: "n", count: 49),
  ])
  func `a notation that is not well formed is refused carrying its text`(text: String) {
    #expect(throws: DiagramError.invalidFigureNotation(text)) {
      try FigureNotation(validating: text)
    }
  }
}
