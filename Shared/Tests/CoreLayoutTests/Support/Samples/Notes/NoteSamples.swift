import CoreGeometry

/// Lists of notes kept beside the frozen samples and keyed by their names, so that no sample
/// changes, and the scenes they make.
enum NoteSamples {
  /// The scene of the named sample's notes on its frames as arranged or as today's library
  /// places them, flowing down or right; none for a name no sample has, or a note naming an
  /// item the sample lacks.
  static func scene(
    named name: String,
    pins: [NotePin],
    isArranged: Bool,
    flowsDown: Bool,
  ) -> NoteScene? {
    if let sample = plain(named: name) {
      let frames = isArranged ? sample.arranged(flowsDown: flowsDown) : sample.today(
        flowsDown: flowsDown,
      )
      return NoteScene(sample: sample, pins: pins, frames: frames)
    }
    if let sample = grouped(named: name) {
      let frames = isArranged ? sample.arranged(flowsDown: flowsDown) : sample.today(
        flowsDown: flowsDown,
      )
      return NoteScene(sample: sample, pins: pins, frames: frames)
    }

    return nil
  }

  /// How many notes of the lists name a sample that does not exist, an item the sample
  /// lacks, or a card whose size is not a note's.
  static func malformedNotes(in lists: [String: [NotePin]]) -> Int {
    lists.reduce(0) { sum, list in
      sum + list.value.count { pin in
        !isWellFormed(pin, in: list.key)
      }
    }
  }

  /// Every item that carries a note, with its sample's name.
  static func pinnedItems(in lists: [String: [NotePin]]) -> Set<String> {
    Set(
      lists.flatMap { list in
        list.value.map { pin in
          "\(list.key) \(pin.item)"
        }
      },
    )
  }

  /// How many items carry more than one note.
  static func itemsWithSeveralNotes(in lists: [String: [NotePin]]) -> Int {
    lists.values.reduce(0) { sum, pins in
      sum + Dictionary(grouping: pins, by: \.item).values.count { $0.count > 1 }
    }
  }

  private static func plain(named name: String) -> LayoutSample? {
    (LayoutSample.tuned + LayoutSample.heldOut).first { sample in
      sample.name == name
    }
  }

  private static func grouped(named name: String) -> GroupedSample? {
    (GroupedSample.tuned + GroupedSample.heldOut + GroupedSample.heldOutSecond).first { sample in
      sample.name == name
    }
  }

  private static func isWellFormed(
    _ pin: NotePin,
    in name: String,
  ) -> Bool {
    let counts: (boxes: Int, links: Int)
    if let sample = plain(named: name) {
      counts = (sample.sizes.count, sample.links.count)
    } else if let sample = grouped(named: name) {
      counts = (sample.sizes.count, sample.links.count)
    } else {
      return false
    }

    let isSized = pin.size.width == NotePin.width && (40 ... 200).contains(pin.size.height)
    switch pin.item {
    case let .box(place):
      return isSized && (0 ..< counts.boxes).contains(place)
    case let .link(place):
      return isSized && (0 ..< counts.links).contains(place)
    }
  }
}
