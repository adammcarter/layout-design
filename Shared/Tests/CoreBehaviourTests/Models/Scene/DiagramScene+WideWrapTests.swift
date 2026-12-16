import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A diagram's first layout wraps a long rank onto several lines; a diagram with a shape the
/// person placed is not laid out again, so that shape stays exactly where it was put.
struct DiagramSceneWideWrapTests {
  private static func names(_ count: Int) -> [String] {
    (0 ..< count).map { index in
      "n\(index)"
    }
  }

  private static func connectors(_ count: Int) throws -> [DiagramConnector] {
    try names(count).map { name in
      try Sample.connector("to-\(name)", from: "hub", to: name)
    }
  }

  @Test
  func `a first layout of a shape joined to 30 others wraps them onto several rows`() throws {
    let shapes = try [Sample.shape("hub")] + Self.names(30).map { name in
      try Sample.shape(name)
    }

    let scene = try Sample.scene(shapes, connectors: Self.connectors(30))

    let frames = Sample.frames(in: scene)
    let rows = try Set(Self.names(30).map { name in
      try #require(frames[name]).minY
    })
    #expect(rows.count > 1)
  }

  @Test(arguments: [FlowDirection.down, .right])
  func `a placed shape joined to 30 new ones never moves`(direction: FlowDirection) throws {
    let hub = try Sample.box("hub", x: 300, y: 200)
    let shapes = try [hub] + Self.names(30).map { name in
      try Sample.shape(name)
    }

    let alone = try Sample.scene([hub], connectors: [], direction: direction)
    let scene = try Sample.scene(shapes, connectors: Self.connectors(30), direction: direction)

    #expect(Sample.frames(in: scene)["hub"] == Sample.frames(in: alone)["hub"])
    #expect(Sample.frames(in: scene)["hub"]?.origin == Point(x: 300, y: 200))
  }
}
