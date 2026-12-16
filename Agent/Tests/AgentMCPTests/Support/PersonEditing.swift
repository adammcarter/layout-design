import CoreDiagram
import DiagramFiles
import Foundation
import Testing

/// What the person does in the Mac app, as the tool sees it: the app saves the diagram's file.
func personEdits(
  _ name: String,
  in project: URL,
  _ edit: (Diagram) throws -> Diagram,
) throws {
  try save(edit(savedDiagram(name, in: project)), as: name, in: project)
}

/// The diagram with one shape changed in place.
func changingShape(
  _ id: String,
  in diagram: Diagram,
  _ change: (inout DiagramShape) -> Void,
) throws -> Diagram {
  var shape = try #require(diagram.shapes.first { shape in shape.id.rawValue == id })
  change(&shape)
  return try diagram.applying([.changeShape(shape)])
}
