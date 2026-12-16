import CoreBehaviour
import CoreDiagram

extension AgentToolRunner {
  /// add_note: pins a note to a box or arrow, or adds a free one, from outside a window, so it
  /// is saved where it lands and nothing already drawn moves.
  func addNote(_ arguments: ToolArguments) throws(AgentToolError) -> String {
    let name = try DiagramName(validating: arguments.string("diagram") ?? "")
    let request: NoteRequest
    do throws(ItemRefusal) {
      request = try NoteRequest(arguments.values)
    } catch {
      throw .itemRefused(error)
    }

    let measurer = measurer
    var made: ItemIdentifier?
    _ = try updateDiagram(named: name, startingFrom: nil) { diagram in
      if let about = request.about, !ItemLookup.contains(about, in: diagram) {
        throw ItemRefusal.notInDiagram([about])
      }

      let identifier = diagram.newNoteIdentifier()
      made = identifier
      let note = try request.makeNote(id: identifier)
      return try diagram.applyingFromOutside([.addNote(note)], measurer: measurer)
    }

    let identifier = made?.rawValue ?? ""
    guard let about = request.about else {
      return "Added \(identifier) to \(name.rawValue)."
    }

    return "Added \(identifier) to \(name.rawValue), about \(about)."
  }
}
