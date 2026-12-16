import CoreBehaviour
import CoreDiagram
import CoreGeometry
import DiagramFiles
import Testing
@testable import AppUI

extension DropStage {
  /// The boxes waiting for the scene to arrange them, with `note-1` on `a` and no place.
  static func noted() throws -> Diagram {
    try diagram(placed: false).applying([
      .addNote(
        DiagramNote(
          id: identifier("note-1"),
          text: "Pinned",
          pinnedTo: identifier("a"),
          position: nil,
        ),
      ),
    ])
  }

  /// The named note's card where the window draws it.
  static func card(
    of name: String,
    in live: LiveDiagram,
  ) throws -> Rect {
    try #require(live.scene.notes.first { $0.id.rawValue == name }).frame
  }

  /// The diagram the system would write for the document now, read back from those bytes.
  func reread() throws -> Diagram {
    try DiagramFile.decode(saved())
  }
}
