import CoreGeometry
import CoreLayout

extension GroupedSample {
  /// The routes of the sample's links between a placement of its boxes and groups, a group
  /// that holds boxes being open to routes.
  func routes(between frames: [Rect]) -> [Route] {
    let isGroup = GroupTree.isGroup(holders: GroupTree.holders(of: containers))

    return Routing(
      of: frames.indices.map { box in
        RoutingBox(frame: frames[box], isOpen: isGroup[box], container: containers[box])
      },
      joinedBy: links.map { link in
        RoutingLink(from: link.from, to: link.to, label: link.label)
      },
    ).routes
  }

  /// The score of the sample's routes between a placement of its boxes and groups, counted
  /// against the boxes that hold nothing. A route may run through its own group, so each
  /// group is taken out of the count: it stands as a point far from everything.
  func routeScore(between frames: [Rect]) -> RouteScore {
    let isGroup = GroupTree.isGroup(holders: GroupTree.holders(of: containers))
    let far = Rect(x: -1_000_000, y: -1_000_000, width: 0, height: 0)

    return RouteScore(
      frames: zip(frames, isGroup).map { frame, isGroup in
        isGroup ? far : frame
      },
      links: links,
      routes: routes(between: frames),
    )
  }

  /// How many times a route runs through a group that neither end of its link is, or is
  /// inside, between a placement of the sample's boxes and groups.
  func routesThroughOtherGroups(between frames: [Rect]) -> Int {
    GroupRoutes.throughOtherGroups(
      frames: frames,
      containers: containers,
      links: links,
      routes: routes(between: frames),
    )
  }
}
