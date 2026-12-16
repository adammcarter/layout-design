import Testing

struct RoomSearchSamplesTests {
  @Test(arguments: NoteSampleFlow.all)
  func `every tuned note finds room and breaks no rule`(flow: NoteSampleFlow) throws {
    let pins = try #require(NoteSamples.tuned[flow.name])
    let scene = try #require(
      NoteSamples.scene(
        named: flow.name,
        pins: pins,
        isArranged: flow.isArranged,
        flowsDown: flow.flowsDown,
      ),
    )

    let score = try #require(NoteScore(scene: scene, origins: scene.roomOrigins))

    #expect(score.brokenRules == scene.notes.map { _ in [] })
  }

  @Test(arguments: [true, false])
  func `over every tuned sample no note breaks a rule and none is without room`(
    isArranged: Bool,
  ) throws {
    var breaking = 0
    var noRoom = 0
    for name in NoteSamples.tuned.keys.sorted() {
      for flowsDown in [true, false] {
        let pins = try #require(NoteSamples.tuned[name])
        let scene = try #require(
          NoteSamples.scene(
            named: name,
            pins: pins,
            isArranged: isArranged,
            flowsDown: flowsDown,
          ),
        )
        let score = try #require(NoteScore(scene: scene, origins: scene.roomOrigins))
        breaking += score.notesBreakingRules
        noRoom += score.noRoom
      }
    }

    #expect(breaking == 0)
    #expect(noRoom == 0)
  }
}

/// One tuned sample's name, on one kind of frames, in one flow.
struct NoteSampleFlow: Sendable, CustomTestStringConvertible {
  static let all = NoteSamples.tuned.keys.sorted().flatMap { name in
    [true, false].flatMap { isArranged in
      [true, false].map { flowsDown in
        NoteSampleFlow(name: name, isArranged: isArranged, flowsDown: flowsDown)
      }
    }
  }

  let name: String
  let isArranged: Bool
  let flowsDown: Bool

  var testDescription: String {
    "\(name), \(isArranged ? "as arranged" : "today's frames"), \(flowsDown ? "down" : "right")"
  }
}
