/// The places a search has reached and not yet looked on from, the most promising first.
struct RouteHeap {
  struct Entry {
    /// What the whole way costs at best if it goes through this place.
    let promise: Double

    /// What the way to this place costs.
    let cost: Double

    let state: Int

    /// How many entries were added before this one; the earlier of two as promising goes
    /// first, so a search always takes the same way.
    fileprivate let order: Int

    fileprivate func isBefore(_ other: Entry) -> Bool {
      promise != other.promise ? promise < other.promise : order < other.order
    }
  }

  private var entries: [Entry] = []
  private var added = 0

  mutating func add(
    state: Int,
    cost: Double,
    promise: Double,
  ) {
    entries.append(Entry(promise: promise, cost: cost, state: state, order: added))
    added += 1

    var place = entries.count - 1
    while place > 0 {
      let parent = (place - 1) / 2
      guard entries[place].isBefore(entries[parent]) else {
        break
      }

      entries.swapAt(place, parent)
      place = parent
    }
  }

  mutating func takeFirst() -> Entry? {
    guard let first = entries.first, let last = entries.popLast() else {
      return nil
    }
    guard !entries.isEmpty else {
      return first
    }

    entries[0] = last
    var place = 0
    while true {
      var best = place
      let left = 2 * place + 1
      if left < entries.count, entries[left].isBefore(entries[best]) {
        best = left
      }
      if left + 1 < entries.count, entries[left + 1].isBefore(entries[best]) {
        best = left + 1
      }
      guard best != place else {
        break
      }

      entries.swapAt(place, best)
      place = best
    }

    return first
  }
}
