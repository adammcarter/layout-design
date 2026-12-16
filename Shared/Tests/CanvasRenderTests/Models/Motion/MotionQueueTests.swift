import CanvasRender
import Testing

/// A change that lands while another plays waits for it to end; a newer one folds into the one
/// waiting, so at most one plays and one waits, and every change that landed is played.
struct MotionQueueTests {
  /// A change standing for every change folded into it, by name, oldest first.
  private struct Step: Equatable {
    let names: [String]

    init(_ names: String...) {
      self.names = names
    }

    init(names: [String]) {
      self.names = names
    }

    func folding(_ newer: Step) -> Step {
      Step(names: names + newer.names)
    }
  }

  /// The queue after the named changes landed, one after another, with none ending, and what
  /// each landing gave back to be played.
  private static func landing(_ names: [String]) -> (MotionQueue<Step>, [Step?]) {
    var queue = MotionQueue<Step>()
    var played: [Step?] = []
    for name in names {
      played.append(queue.land(Step(name)) { older, newer in
        older.folding(newer)
      })
    }
    return (queue, played)
  }

  @Test
  func `a new queue plays nothing and holds nothing`() {
    let queue = MotionQueue<Step>()

    #expect(queue.isEmpty)
    #expect(queue.playing == nil)
    #expect(queue.waiting == nil)
  }

  @Test
  func `a change that lands while nothing plays plays at once`() {
    let (queue, played) = Self.landing(["first"])

    #expect(played == [Step("first")])
    #expect(queue.playing == Step("first"))
    #expect(queue.waiting == nil)
    #expect(!queue.isEmpty)
  }

  @Test(arguments: [
    (["first", "second"], ["second"]),
    (["first", "second", "third"], ["second", "third"]),
    (["first", "second", "third", "fourth", "fifth"], ["second", "third", "fourth", "fifth"]),
  ])
  func `changes that land while one plays wait as one, folded oldest first`(
    names: [String],
    folded: [String],
  ) {
    let (queue, played) = Self.landing(names)

    #expect(played.first == Step("first"))
    #expect(played.dropFirst().allSatisfy { $0 == nil })
    #expect(queue.playing == Step("first"))
    #expect(queue.waiting == Step(names: folded))
  }

  @Test
  func `a second change the same as the first still waits and plays`() {
    var (queue, _) = Self.landing(["same", "same"])

    #expect(queue.waiting == Step("same"))
    #expect(queue.finish() == Step("same"))
    #expect(queue.playing == Step("same"))
  }

  @Test
  func `when the change playing ends, the one waiting plays, then nothing`() {
    var (queue, _) = Self.landing(["first", "second", "third"])

    let next = queue.finish()

    #expect(next == Step("second", "third"))
    #expect(queue.playing == Step("second", "third"))
    #expect(queue.waiting == nil)
    #expect(queue.finish() == nil)
    #expect(queue.isEmpty)
  }

  @Test
  func `an end with nothing playing gives nothing back`() {
    var queue = MotionQueue<Step>()

    #expect(queue.finish() == nil)
    #expect(queue.isEmpty)
  }

  @Test(arguments: [[], ["first"], ["first", "second"], ["first", "second", "third"]])
  func `clearing lets go of what plays and what waits`(names: [String]) {
    var (queue, _) = Self.landing(names)

    queue.clear()

    #expect(queue.isEmpty)
    #expect(queue.playing == nil)
    #expect(queue.waiting == nil)
    #expect(queue.finish() == nil)
  }

  @Test
  func `a change that lands after the queue empties plays at once again`() {
    var (queue, _) = Self.landing(["first"])
    _ = queue.finish()

    let played = queue.land(Step("later")) { older, newer in
      older.folding(newer)
    }

    #expect(played == Step("later"))
    #expect(queue.waiting == nil)
  }
}
