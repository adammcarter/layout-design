import CoreGeometry
import CoreLayout

/// Counts of routes against the groups of a placement.
enum GroupRoutes {
  /// Pairs of a route and a group where the route runs through the group though neither
  /// end of its link is the group or inside it.
  static func throughOtherGroups(
    frames: [Rect],
    containers: [Int?],
    links: [SampleLink],
    routes: [Route],
  ) -> Int {
    let holders = GroupTree.holders(of: containers)
    let isGroup = GroupTree.isGroup(holders: holders)
    var count = 0
    for (link, route) in zip(links, routes) {
      guard frames.indices.contains(link.from), frames.indices.contains(link.to) else {
        continue
      }

      let own = Set([link.from, link.to] + holders[link.from] + holders[link.to])
      let stretches = Stretch.stretches(of: route.points)
      count += frames.indices.count { group in
        isGroup[group] && !own.contains(group) && stretches.contains { stretch in
          stretch.runs(through: frames[group])
        }
      }
    }

    return count
  }
}
