import CoreDiagram
import CoreGeometry
import CorePresets
import Testing

struct FigurePresetTests {
  @Test
  func `the mermaid preset's word is mermaid`() {
    #expect(FigurePreset.mermaid.word == "mermaid")
  }

  @Test(arguments: FigurePreset.allCases)
  func `every preset's notation is its word and reads back as the preset`(
    preset: FigurePreset,
  ) throws {
    let notation = try preset.notation()
    let figure = try DiagramFigure(
      id: ItemIdentifier(validating: "figure-1"),
      title: "",
      notation: notation,
      source: "graph TD",
      position: nil,
      size: Size(width: 200, height: 100),
    )

    #expect(notation.rawValue == preset.word)
    #expect(FigurePreset(describing: figure) == preset)
  }

  @Test
  func `a figure in a notation no preset has reads back as none`() throws {
    let figure = try DiagramFigure(
      id: ItemIdentifier(validating: "figure-1"),
      title: "",
      notation: FigureNotation(validating: "sketch"),
      source: "a",
      position: nil,
      size: Size(width: 200, height: 100),
    )

    #expect(FigurePreset(describing: figure) == nil)
  }
}
