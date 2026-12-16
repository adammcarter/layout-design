import MermaidRender

/// What a figure's picture is drawn from: its text and the appearance of the canvas it sits on.
struct FigurePictureKey: Hashable {
  let source: String
  let appearance: MermaidAppearance
}
