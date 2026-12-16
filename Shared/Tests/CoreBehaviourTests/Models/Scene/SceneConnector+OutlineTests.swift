import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Where a line ends on a shape whose outline is not its frame.
struct SceneConnectorOutlineTests {
  private static func pair(endForm: ShapeForm) throws -> [SceneConnector] {
    try Sample.scene(
      [Sample.box("a", x: 0), Sample.box("b", x: 300, form: endForm)],
      connectors: [
        Sample.connector("there", from: "a", to: "b", endHead: .filled),
        Sample.connector("back", from: "b", to: "a"),
      ],
    ).connectors
  }

  @Test(arguments: [ShapeForm.ellipse, .diamond])
  func `a line to the middle of a round form's side ends on its frame`(form: ShapeForm) throws {
    let connector = try Sample.sceneConnector(
      Sample.connector("c", from: "a", to: "b"),
      endForm: form,
    )

    #expect(connector.points == [Point(x: 100, y: 20), Point(x: 300, y: 20)])
  }

  @Test
  func `a line off the middle of a diamond's side carries on to the diamond's edge`() throws {
    let connectors = try Self.pair(endForm: .diamond)

    #expect(connectors.map(\.points) == [
      [Point(x: 100, y: 12), Point(x: 320, y: 12)],
      [Point(x: 320, y: 28), Point(x: 100, y: 28)],
    ])
    #expect(connectors.first?.endHead?.tip == Point(x: 320, y: 12))
  }

  @Test
  func `a line off the middle of an ellipse's side carries on to the ellipse's edge`() throws {
    let connectors = try Self.pair(endForm: .ellipse)

    let end = try #require(connectors.first?.points.last)
    let start = try #require(connectors.last?.points.first)

    #expect(abs(end.x - (350 - 50 * 0.84.squareRoot())) < 0.000_001)
    #expect(end.y == 12)
    #expect(start == Point(x: end.x, y: 28))
  }

  @Test
  func `a line down into a diamond off its middle carries on to the diamond's edge`() throws {
    let connectors = try Sample.scene(
      [Sample.box("a", x: 0), Sample.box("b", x: 0, y: 200, form: .diamond)],
      connectors: [
        Sample.connector("there", from: "a", to: "b"),
        Sample.connector("back", from: "b", to: "a"),
      ],
    ).connectors

    #expect(connectors.first?.points == [Point(x: 42, y: 40), Point(x: 42, y: 203.2)])
  }
}
