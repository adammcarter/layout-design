import CanvasRender
import CoreDiagram
import CoreGeometry

/// The items a change from outside changed the content of while no part of them was in view,
/// counted until the person sees them: an item leaves the count once any part of it is in view,
/// when it is removed, when the person's own edit changes it, or when the person asks to be shown
/// them all. Each waits to ring: once it first comes into view, by whatever route, the change
/// ring plays round it once, timed in the seconds handed to `pass`. Removed or edited by the
/// person, it rings no more. Each keeps the agent known to have made its change, if any, until it
/// is let go of, so its ring shows that agent's colour and name. Kept in memory only, one count
/// to a window.
struct UnseenChanges: Equatable, Sendable {
  /// The items counted.
  private(set) var items: Set<ItemIdentifier> = [] {
    didSet {
      keepOwners()
    }
  }

  /// The items whose ring waits for them to come into view.
  private var waiting: Set<ItemIdentifier> = [] {
    didSet {
      keepOwners()
    }
  }

  /// The items whose ring plays, by the seconds since it began.
  private var ringing: [ItemIdentifier: Double] = [:] {
    didSet {
      keepOwners()
    }
  }

  /// The agent known to have made the change of each item counted, or whose ring waits or
  /// plays.
  private(set) var owners: [ItemIdentifier: ChangeOwner] = [:]

  /// How many items are counted.
  var count: Int {
    items.count
  }

  /// Whether no item is counted.
  var isEmpty: Bool {
    items.isEmpty
  }

  /// The items counted, or whose ring waits or plays.
  var marked: Set<ItemIdentifier> {
    items.union(waiting).union(ringing.keys)
  }

  /// Whether any item's ring waits or plays.
  var hasRings: Bool {
    !waiting.isEmpty || !ringing.isEmpty
  }

  /// How opaque the ring round each item that has come into view is, as a change's own ring
  /// plays from its start (`CanvasMotion.ring(at:)`).
  var rings: [ItemIdentifier: Double] {
    ringing
      .mapValues(CanvasMotion.ring(at:))
      .filter { _, opacity in
        opacity > 0
      }
  }

  /// Counts each of the changed items, given with its frame, no part of which is in view, and has
  /// its ring wait, keeping the owner of its change, if any; an item counted already counts once.
  mutating func land(
    _ changed: [ItemIdentifier: Rect],
    in view: Rect,
    owners: [ItemIdentifier: ChangeOwner] = [:],
  ) {
    for (item, frame) in changed where !frame.intersects(view) {
      items.insert(item)
      waiting.insert(item)
      self.owners[item] = owners[item]
      ringing[item] = nil
    }
  }

  /// Lets go of each item with any part in view, and of each item the frames, those of every item
  /// the scene now holds, lack. The ring of each waiting item in view begins, unless told not to
  /// yet. Answers whether a ring began.
  @discardableResult
  mutating func look(
    at view: Rect,
    frames: [ItemIdentifier: Rect],
    startingRings isStarting: Bool = true,
  ) -> Bool {
    let isOutOfView = { (item: ItemIdentifier) -> Bool in
      frames[item].map { frame in
        !frame.intersects(view)
      } ?? false
    }
    items = items.filter(isOutOfView)
    ringing = ringing.filter { item, _ in
      frames[item] != nil
    }
    waiting = waiting.filter { item in
      frames[item] != nil
    }
    guard isStarting else {
      return false
    }

    let come = waiting.filter { item in
      !isOutOfView(item)
    }
    for item in come {
      ringing[item] = 0
    }
    waiting.subtract(come)
    return !come.isEmpty
  }

  /// Lets go of the items the person's own edit changed, rings and all.
  mutating func edited(_ changed: Set<ItemIdentifier>) {
    items.subtract(changed)
    waiting.subtract(changed)
    for item in changed {
      ringing[item] = nil
    }
  }

  /// Lets go of every item counted, as when the person asks to be shown them; their rings wait.
  mutating func clear() {
    items = []
  }

  /// Has the ring of each item asked for wait to play from its start as soon as the item is in
  /// view, without counting it: as when the person asks to be shown it.
  mutating func ring(
    _ asked: Set<ItemIdentifier>,
    owners: [ItemIdentifier: ChangeOwner] = [:],
  ) {
    waiting.formUnion(asked)
    for item in asked {
      self.owners[item] = owners[item]
      ringing[item] = nil
    }
  }

  /// Lets go of the owner of each item no longer counted, waiting or ringing.
  private mutating func keepOwners() {
    let marked = marked
    let isStale = owners.keys.contains { item in
      !marked.contains(item)
    }
    if isStale {
      owners = owners.filter { item, _ in
        marked.contains(item)
      }
    }
  }

  /// Moves every ring playing on by the seconds, and lets go of each that has played out.
  mutating func pass(_ seconds: Double) {
    ringing = ringing.compactMapValues { age in
      age + seconds < CanvasMotion.ringTime ? age + seconds : nil
    }
  }
}
