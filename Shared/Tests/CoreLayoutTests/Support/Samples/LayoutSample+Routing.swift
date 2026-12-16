import CoreGeometry
import CoreLayout

extension LayoutSample {
  /// How the routing under test draws the sample's links between the given frames, counted.
  func routeScore(between frames: [Rect]) -> RouteScore {
    let routing = Routing(
      of: frames.map { frame in
        RoutingBox(frame: frame)
      },
      joinedBy: links.map { link in
        RoutingLink(from: link.from, to: link.to, label: link.label)
      },
    )

    return RouteScore(frames: frames, links: links, routes: routing.routes)
  }

  /// The sample's routes counted in both flows: between its boxes as the layout arranges
  /// them, or as today's library places them.
  func routeScores(isArranged: Bool) -> [RouteScore] {
    [true, false].map { flowsDown in
      routeScore(
        between: isArranged ? arranged(flowsDown: flowsDown) : today(flowsDown: flowsDown),
      )
    }
  }
}
