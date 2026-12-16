import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// An edit begun on a named item is the edit a double-click on it starts.
struct CanvasSessionBeginTextEditTests {
  @Test(arguments: ["a", "g", "note-1", "a--b"])
  func `an edit begun on an item is the edit a double-click on it starts`(name: String) throws {
    let diagram = try TextSample.diagram()
    var clicked = CanvasSession()
    try clicked.doubleClick(name, of: diagram)
    try #require(clicked.textEdit?.item.rawValue == name)
    var begun = CanvasSession()

    try begun.beginTextEdit(
      of: Sample.identifier(name),
      on: TextSample.scene(of: diagram),
      of: diagram,
    )

    #expect(begun == clicked)
  }

  @Test
  func `beginning an edit on an item that is not there does nothing`() throws {
    let diagram = try TextSample.diagram()
    var begun = CanvasSession()

    try begun.beginTextEdit(
      of: Sample.identifier("gone"),
      on: TextSample.scene(of: diagram),
      of: diagram,
    )

    #expect(begun == CanvasSession())
  }
}
