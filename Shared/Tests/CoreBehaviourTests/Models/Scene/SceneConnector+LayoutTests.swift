import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct SceneConnectorLayoutTests {
  @Test
  func `a plain connector is a line between the facing sides of its two shapes`() throws {
    let connector = try Sample.sceneConnector(Sample.connector("c", from: "a", to: "b"))

    #expect(connector.id.rawValue == "c")
    #expect(connector.points == [Point(x: 100, y: 20), Point(x: 300, y: 20)])
    #expect(connector.line == Sample.line)
    #expect(connector.startHead == nil)
    #expect(connector.endHead == nil)
    #expect(connector.label == nil)
    #expect(connector.badge == nil)
  }

  @Test(arguments: [ConnectorHead.filled, .open])
  func `a head at the end points into the shape the connector ends at`(
    head: ConnectorHead,
  ) throws {
    let connector = try Sample.sceneConnector(
      Sample.connector("c", from: "a", to: "b", endHead: head),
    )

    #expect(
      connector.endHead == SceneHead(
        head: head,
        tip: Point(x: 300, y: 20),
        leftCorner: Point(x: 292, y: 16.5),
        rightCorner: Point(x: 292, y: 23.5),
      ),
    )
    #expect(connector.startHead == nil)
  }

  @Test
  func `a head at the start points into the shape the connector starts at`() throws {
    let connector = try Sample.sceneConnector(
      Sample.connector("c", from: "a", to: "b", startHead: .filled),
    )

    #expect(
      connector.startHead == SceneHead(
        head: .filled,
        tip: Point(x: 100, y: 20),
        leftCorner: Point(x: 108, y: 23.5),
        rightCorner: Point(x: 108, y: 16.5),
      ),
    )
    #expect(connector.endHead == nil)
  }

  @Test
  func `a head on a line running down points down`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.box("b", x: 0, y: 200)],
      connectors: [Sample.connector("c", from: "a", to: "b", endHead: .filled)],
    )

    let connector = try #require(scene.connectors.first)

    #expect(connector.points == [Point(x: 50, y: 40), Point(x: 50, y: 200)])
    #expect(
      connector.endHead == SceneHead(
        head: .filled,
        tip: Point(x: 50, y: 200),
        leftCorner: Point(x: 53.5, y: 192),
        rightCorner: Point(x: 46.5, y: 192),
      ),
    )
  }

  @Test
  func `a line with no length has no heads`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.box("b", x: 100)],
      connectors: [
        Sample.connector("c", from: "a", to: "b", startHead: .filled, endHead: .filled),
      ],
    )

    let connector = try #require(scene.connectors.first)

    #expect(connector.points == [Point(x: 100, y: 20), Point(x: 100, y: 20)])
    #expect(connector.startHead == nil)
    #expect(connector.endHead == nil)
  }

  @Test
  func `a label sits in a pill centred on the middle of the line`() throws {
    let connector = try Sample.sceneConnector(
      Sample.connector("c", from: "a", to: "b", label: "calls"),
    )

    #expect(
      connector.label == SceneLabel(
        frame: Rect(x: 175.5, y: 11.5, width: 49, height: 17),
        cornerRadius: 8.5,
        texts: [
          SceneText(
            text: "calls",
            role: .connectorLabel,
            frame: Rect(x: 182.5, y: 13.5, width: 35, height: 13),
            isCentered: true,
            isStruckThrough: false,
          ),
        ],
      ),
    )
  }

  @Test
  func `a subtitle sits under the label in the same pill`() throws {
    let connector = try Sample.sceneConnector(
      Sample.connector("c", from: "a", to: "b", label: "calls", subtitle: "HTTPS/2"),
    )

    let label = try #require(connector.label)

    #expect(label.frame == Rect(x: 168.5, y: 4.5, width: 63, height: 31))
    #expect(label.cornerRadius == 9)
    #expect(label.texts.map(\.text) == ["calls", "HTTPS/2"])
    #expect(label.texts.map(\.role) == [.connectorLabel, .connectorSubtitle])
    #expect(
      label.texts.map(\.frame) == [
        Rect(x: 175.5, y: 6.5, width: 49, height: 13),
        Rect(x: 175.5, y: 21.5, width: 49, height: 12),
      ],
    )
  }

  @Test
  func `a subtitle alone still gets a pill`() throws {
    let connector = try Sample.sceneConnector(
      Sample.connector("c", from: "a", to: "b", subtitle: "gRPC"),
    )

    let label = try #require(connector.label)

    #expect(label.frame == Rect(x: 179, y: 12, width: 42, height: 16))
    #expect(label.texts.map(\.role) == [.connectorSubtitle])
  }

  @Test
  func `a long label is cut to the widest a label may be`() throws {
    let connector = try Sample.sceneConnector(
      Sample.connector("c", from: "a", to: "b", label: Sample.text(count: 40)),
    )

    let label = try #require(connector.label)

    #expect(label.frame.size.width == 254)
    #expect(label.texts.first?.frame.size.width == 240)
  }

  @Test
  func `a badge sits right after the label`() throws {
    var stored = try Sample.connector("c", from: "a", to: "b", label: "calls")
    stored.badge = Sample.badge

    let connector = try Sample.sceneConnector(stored)

    #expect(
      connector.badge == SceneBadge(
        text: "NEW",
        color: Sample.badge.color,
        frame: Rect(x: 228.5, y: 12.5, width: 33, height: 15),
      ),
    )
  }

  @Test
  func `a badge with no label sits on the middle of the line`() throws {
    var stored = try Sample.connector("c", from: "a", to: "b")
    stored.badge = Sample.badge

    let connector = try Sample.sceneConnector(stored)

    #expect(connector.badge?.frame == Rect(x: 183.5, y: 12.5, width: 33, height: 15))
  }

  @Test
  func `a connector from a shape to itself loops round the shape's corner`() throws {
    let scene = try Sample.scene(
      [Sample.shape("a", at: .zero, size: Size(width: 100, height: 80))],
      connectors: [Sample.connector("c", from: "a", to: "a", endHead: .filled)],
    )

    let connector = try #require(scene.connectors.first)

    #expect(
      connector.points == [
        Point(x: 76, y: 0),
        Point(x: 76, y: -24),
        Point(x: 124, y: -24),
        Point(x: 124, y: 24),
        Point(x: 100, y: 24),
      ],
    )
    #expect(connector.endHead?.tip == Point(x: 100, y: 24))
    #expect(connector.endHead?.leftCorner == Point(x: 108, y: 27.5))
  }
}
