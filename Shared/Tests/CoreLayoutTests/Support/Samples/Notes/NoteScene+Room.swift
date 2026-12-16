import CoreGeometry
import CoreLayout

extension NoteScene {
  /// The scene's notes as requests for room, in the diagram's order, as the scene will make
  /// them: each note's card size and item, and as its stack the place of the first note on
  /// the same item.
  var roomRequests: [RoomRequest] {
    notes.map { note in
      RoomRequest(
        size: note.size,
        anchor: note.frame,
        stack: notes.firstIndex { $0.item == note.item } ?? 0,
      )
    }
  }

  /// The origins `RoomSearch` gives the notes, with the scene's walls, routes and group
  /// frames as the scene will give them.
  var roomOrigins: [Point] {
    RoomSearch(
      walls: walls,
      lines: lines,
      borders: borders,
    ).origins(for: roomRequests)
  }
}
