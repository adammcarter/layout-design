import CoreDiagram
import CoreGeometry
import CorePresets
import Foundation

/// A sequence diagram's Mermaid text, short enough to read in a test.
let sequenceText = """
sequenceDiagram
  Web->>API: place order
  API-->>Web: order id
"""

/// A Mermaid block, for tests.
func mermaidBlock(
  _ id: String,
  title: String = "",
  source: String = sequenceText,
  position: DiagramPosition? = nil,
  size: Size = Size(width: 300, height: 200),
) throws -> DiagramFigure {
  try DiagramFigure(
    id: identifier(id),
    title: title,
    notation: FigurePreset.mermaid.notation(),
    source: source,
    position: position,
    size: size,
  )
}

/// The shop diagram with one Mermaid block beside it, checkout-calls, titled "Checkout calls".
func shopWithBlock() throws -> Diagram {
  try shopDiagram().applying([
    .addFigure(mermaidBlock("checkout-calls", title: "Checkout calls")),
  ])
}
