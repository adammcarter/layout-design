import CoreDiagram
import CoreGeometry
import Testing
@testable import AppUI

/// The File menu's picture command: its title, and when it is dimmed.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct ExportCommandTests {
  @Test
  func `the File menu offers Export as PNG alone`() {
    #expect(ExportCommand.fileMenu == [.exportPNG])
    #expect(ExportCommand.fileMenu.map(\.title) == ["Export as PNG…"])
  }

  @Test(arguments: ExportCommand.fileMenu)
  func `with no document window in front it is dimmed`(command: ExportCommand) {
    #expect(!command.isEnabled(in: nil))
  }

  @Test(arguments: ExportCommand.fileMenu)
  func `with nothing in the diagram it is dimmed`(command: ExportCommand) {
    let live = LiveDiagram(diagram: Diagram(title: "Empty", direction: .down))

    #expect(!command.isEnabled(in: live))
  }

  /// What a diagram holds when a command is chosen on it.
  enum Holding: String, CaseIterable, Sendable {
    case box
    case note
    case card
    case everything

    @MainActor
    func diagram() throws -> Diagram {
      switch self {
      case .box:
        try Diagram(
          title: "",
          direction: .down,
          shapes: [ChangeDiagrams.box("web", title: "Web Shop")],
          connectors: [],
          notes: [],
        )
      case .note:
        try Diagram(
          title: "",
          direction: .down,
          shapes: [],
          connectors: [],
          notes: [ChangeDiagrams.note("note-1")],
        )
      case .card:
        try Diagram(
          title: "",
          direction: .down,
          shapes: [],
          connectors: [],
          notes: [],
          figures: [ChangeDiagrams.card("flow", title: "Flow")],
        )
      case .everything:
        try ExportSample.diagram()
      }
    }
  }

  @Test(arguments: ExportCommand.fileMenu, Holding.allCases)
  func `with anything in the diagram it can be chosen`(
    command: ExportCommand,
    holding: Holding,
  ) throws {
    let live = try LiveDiagram(diagram: holding.diagram())

    #expect(command.isEnabled(in: live))
  }
}
