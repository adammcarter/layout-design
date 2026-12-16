import CoreDiagram
import CoreGeometry
import DiagramFiles
import Foundation
import Testing
import UniformTypeIdentifiers
@testable import AppUI

struct DiagramDocumentTests {
  private static func sampleDiagram() throws -> Diagram {
    let color = DiagramColor(red: 0.2, green: 0.4, blue: 0.6, opacity: 0.12)
    let shape = try DiagramShape(
      id: ItemIdentifier(validating: "orders"),
      form: .rectangle,
      title: "Orders",
      subtitle: "",
      detail: "",
      icon: .hexagon,
      fill: color,
      outline: DiagramStroke(color: color, width: 1, pattern: .solid),
      cornerRadius: 12,
      badge: nil,
      isCrossedOut: false,
      container: nil,
      position: DiagramPosition(point: Point(x: 10, y: 20), isPlacedByPerson: true),
      size: nil,
      presetName: nil,
    )
    return try Diagram(
      title: "Checkout",
      direction: .down,
      shapes: [shape],
      connectors: [],
      notes: [],
    )
  }

  @Test
  func `a saved diagram opens as the same diagram`() throws {
    let diagram = try Self.sampleDiagram()

    let document = try DiagramDocument(data: DiagramFile.encode(diagram))

    #expect(document.diagram == diagram)
  }

  @Test(
    arguments: [
      Data("not json".utf8),
      Data(
        (#"{"format":1,"title":"Old","layout":{"direction":"down"},"# +
          #""nodes":[{"id":"api","kind":"service","name":"API"}]}"#).utf8,
      ),
    ],
  )
  func `a file that is not a diagram is refused`(data: Data) {
    #expect(throws: DiagramFileError.self) {
      try DiagramDocument(data: data)
    }
  }

  @Test
  func `contents the system did not hand over are a file that could not be read`() {
    #expect(throws: DiagramFileError.cannotRead(DiagramDocument.missingContentsReason)) {
      try DiagramDocument.diagram(inContents: nil)
    }
  }

  @Test
  func `contents the system hands over read as their diagram`() throws {
    let diagram = try Self.sampleDiagram()

    #expect(try DiagramDocument.diagram(inContents: DiagramFile.encode(diagram)) == diagram)
  }

  @Test
  func `empty contents are still not a diagram`() {
    #expect(throws: DiagramFileError.notADiagramFile) {
      try DiagramDocument.diagram(inContents: Data())
    }
  }

  @Test
  func `the document reads and writes the diagram type`() {
    #expect(DiagramDocument.readableContentTypes == [.layoutDesignDiagram])
    #expect(DiagramDocument.writableContentTypes == [.layoutDesignDiagram])
  }

  @Test
  func `the snapshot's bytes read back as the diagram the document holds`() throws {
    let diagram = try Self.sampleDiagram()
    let document = DiagramDocument(diagram: Diagram(title: "Before", direction: .right))

    document.hold(diagram)
    let snapshot = try document.snapshot(contentType: .layoutDesignDiagram)

    #expect(snapshot == diagram)
    #expect(try DiagramFile.decode(DiagramDocument.contents(of: snapshot)) == diagram)
    #expect(try DiagramDocument.contents(of: snapshot) == DiagramFile.encode(diagram))
  }

  @Test
  func `a new document is an empty diagram flowing down with no title, and reads back as one`(
  ) throws {
    let document = DiagramDocument()

    let snapshot = try document.snapshot(contentType: .layoutDesignDiagram)

    #expect(snapshot == Diagram(title: "", direction: .down))
    #expect(try DiagramFile.decode(DiagramDocument.contents(of: snapshot)) == snapshot)
  }
}
