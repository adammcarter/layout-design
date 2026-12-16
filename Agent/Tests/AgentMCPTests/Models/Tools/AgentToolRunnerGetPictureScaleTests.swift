import CoreDiagram
import CoreGeometry
import CorePresets
import Foundation
import ImageIO
import MCP
import Testing
@testable import AgentMCP

/// get_picture draws at the scale `PictureScale` chooses: never more than 2000 pixels a side.
struct AgentToolRunnerGetPictureScaleTests {
  @Test
  func `a picture that fits is drawn at two pixels to a point, with no hint`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let picturer = MockDiagramPicturer(byteCount: 100, points: (1000, 400))
    let runner = makeRunner(project: project.url, picturer: picturer)

    let result = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])

    #expect(picturer.scales == [2])
    #expect(try text(of: result) == "The whole of shop, 10 by 20 pixels.")
  }

  @Test(arguments: [[], ["web"]] as [[String]])
  func `a larger picture is drawn at the scale that fits, and says it was drawn small`(
    focus: [String],
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let picturer = MockDiagramPicturer(byteCount: 100, points: (3000, 100))
    let runner = makeRunner(project: project.url, picturer: picturer)
    var arguments: [String: Value] = ["diagram": "shop"]
    if !focus.isEmpty {
      arguments["focus"] = .array(focus.map(Value.string))
    }

    let result = try await runner.run(toolName: "get_picture", arguments: arguments)

    let shown = focus.isEmpty ? "The whole of shop" : "Part of shop round web"
    #expect(result.isError != true)
    #expect(picturer.scales.map(PictureScale.drawn) == [
      PictureScale.choose(width: 3000, height: 100),
    ])
    #expect(try #require(picturer.scales.first) < 2)
    #expect(try text(of: result) == """
    \(shown), 10 by 20 pixels. Drawn small to fit; ask with focus for detail.
    """)
  }

  @Test(arguments: [[], ["web"]] as [[String]])
  func `a picture too large to draw readable is refused, suggesting a focus`(
    focus: [String],
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let picturer = MockDiagramPicturer(byteCount: 100, points: (4001, 100))
    let runner = makeRunner(project: project.url, picturer: picturer)
    var arguments: [String: Value] = ["diagram": "shop"]
    if !focus.isEmpty {
      arguments["focus"] = .array(focus.map(Value.string))
    }

    let result = try await runner.run(toolName: "get_picture", arguments: arguments)

    #expect(result.isError == true)
    #expect(image(of: result) == nil)
    #expect(picturer.scales.isEmpty)
    #expect(try text(of: result).contains("shop is too large to picture whole"))
    #expect(try text(of: result).contains("send focus with the ids"))
  }

  @Test
  func `a picture with no size is told it could not be drawn`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let picturer = MockDiagramPicturer(byteCount: 100, points: nil)
    let runner = makeRunner(project: project.url, picturer: picturer)

    let result = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])

    #expect(result.isError == true)
    #expect(picturer.scales.isEmpty)
    #expect(try text(of: result).contains("could not be drawn"))
  }

  @Test(arguments: [[], ["left", "right"]] as [[String]])
  func `a wide diagram is drawn 2000 pixels wide, whole or in focus`(
    focus: [String],
  ) async throws {
    let project = try project(holding: wide(3000), as: "wide")
    let runner = makeRunner(project: project.url)
    var arguments: [String: Value] = ["diagram": "wide"]
    if !focus.isEmpty {
      arguments["focus"] = .array(focus.map(Value.string))
    }

    let result = try await runner.run(toolName: "get_picture", arguments: arguments)

    let size = try pixelSize(ofBase64: #require(image(of: result)).data)
    #expect(size.width == 2000)
    #expect(size.height == 85)
    let hint = "Drawn small to fit; ask with focus for detail."
    #expect(try text(of: result).hasSuffix("2000 by 85 pixels. \(hint)"))
  }

  @Test(arguments: [[], ["left", "right"]] as [[String]])
  func `a diagram too wide to draw readable is refused, whole or in focus`(
    focus: [String],
  ) async throws {
    let project = try project(holding: wide(5000), as: "wide")
    let runner = makeRunner(project: project.url)
    var arguments: [String: Value] = ["diagram": "wide"]
    if !focus.isEmpty {
      arguments["focus"] = .array(focus.map(Value.string))
    }

    let result = try await runner.run(toolName: "get_picture", arguments: arguments)

    #expect(result.isError == true)
    #expect(image(of: result) == nil)
    #expect(try text(of: result).contains("too large to picture whole"))
  }

  @Test
  func `a focus is scaled by the size of its own part, not the whole diagram's`() async throws {
    let project = try project(holding: wide(3000), as: "wide")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "get_picture",
      arguments: ["diagram": "wide", "focus": ["left"]],
    )

    let size = try pixelSize(ofBase64: #require(image(of: result)).data)
    #expect(size.width == 360)
    #expect(size.height == 260)
    #expect(try text(of: result) == "Part of wide round left, 360 by 260 pixels.")
  }

  /// A diagram of two boxes 100 by 50, side by side and this many points wide in all.
  private func wide(_ width: Double) throws -> Diagram {
    let boxes = try ["left", "right"].map { id in
      try ShapePreset.service.makeShape(
        id: identifier(id),
        title: id,
        subtitle: "",
        detail: "",
        container: nil,
      )
    }
    let size = Size(width: 100, height: 50)
    return try Diagram(
      title: "Wide",
      direction: .right,
      shapes: boxes,
      connectors: [],
      notes: [],
    )
    .applying([
      .resize(identifier("left"), to: size),
      .resize(identifier("right"), to: size),
      .move(
        identifier("left"),
        to: DiagramPosition(point: Point(x: 0, y: 0), isPlacedByPerson: true),
      ),
      .move(
        identifier("right"),
        to: DiagramPosition(point: Point(x: width - 100, y: 0), isPlacedByPerson: true),
      ),
    ])
  }

  /// The width and height of the PNG in the base64 text, read by ImageIO.
  private func pixelSize(ofBase64 text: String) throws -> (width: Int, height: Int) {
    let png = try #require(Data(base64Encoded: text))
    let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
    let picture = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    #expect(png.starts(with: [0x89, 0x50, 0x4E, 0x47]))
    return (picture.width, picture.height)
  }
}
