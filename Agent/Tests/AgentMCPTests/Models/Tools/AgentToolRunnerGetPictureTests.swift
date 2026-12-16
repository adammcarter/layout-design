import CoreDiagram
import CoreGeometry
import CorePresets
import Foundation
import ImageIO
import MCP
import Testing
@testable import AgentMCP

struct AgentToolRunnerGetPictureTests {
  @Test
  func `a picture of the whole diagram is a PNG and one line with its pixel size`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])

    let block = try #require(image(of: result))
    let size = try pixelSize(ofBase64: block.data)
    #expect(result.isError != true)
    #expect(result.content.count == 2)
    #expect(block.mimeType == "image/png")
    #expect(try text(of: result) == "The whole of shop, \(size.width) by \(size.height) pixels.")
  }

  @Test
  func `a picture is two pixels to a point, with a 40-point margin round the focus`(
  ) async throws {
    let box = try ShapePreset.service.makeShape(
      id: identifier("solo"),
      title: "Solo",
      subtitle: "",
      detail: "",
      container: nil,
    )
    let diagram = try Diagram(
      title: "Solo",
      direction: .down,
      shapes: [box],
      connectors: [],
      notes: [],
    )
    .applying([.resize(identifier("solo"), to: Size(width: 100, height: 50))])
    let project = try project(holding: diagram, as: "solo")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "get_picture",
      arguments: ["diagram": "solo", "focus": ["solo"]],
    )

    let size = try pixelSize(ofBase64: #require(image(of: result)).data)
    #expect(size.width == 360)
    #expect(size.height == 260)
  }

  @Test
  func `a picture is drawn light, whatever the Mac's appearance`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])

    let corner = try cornerPixel(ofBase64: #require(image(of: result)).data)
    #expect(corner.allSatisfy { channel in channel > 200 }, "\(corner)")
  }

  @Test
  func `a focus pictures only the boxes named and what lies round them`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let whole = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])
    let part = try await runner.run(
      toolName: "get_picture",
      arguments: ["diagram": "shop", "focus": ["web"]],
    )

    let wholeSize = try pixelSize(ofBase64: #require(image(of: whole)).data)
    let partSize = try pixelSize(ofBase64: #require(image(of: part)).data)
    #expect(part.isError != true)
    #expect(partSize.width < wholeSize.width)
    #expect(partSize.height < wholeSize.height)
    #expect(try text(of: part) == """
    Part of shop round web, \(partSize.width) by \(partSize.height) pixels.
    """)
  }

  @Test
  func `a focus takes groups, and asks for each id once`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let picturer = MockDiagramPicturer(byteCount: 100)
    let runner = makeRunner(project: project.url, picturer: picturer)

    let part = try await runner.run(
      toolName: "get_picture",
      arguments: ["diagram": "shop", "focus": ["shop", "api", "shop"]],
    )
    _ = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])

    #expect(part.isError != true)
    #expect(try picturer.focuses == [[identifier("shop"), identifier("api")], nil])
    #expect(try text(of: part) == "Part of shop round shop, api, 10 by 20 pixels.")
  }

  @Test
  func `an id that is not in the diagram is refused with a sentence`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let picturer = MockDiagramPicturer(byteCount: 100)
    let runner = makeRunner(project: project.url, picturer: picturer)

    let result = try await runner.run(
      toolName: "get_picture",
      arguments: ["diagram": "shop", "focus": ["web", "nowhere"]],
    )

    #expect(result.isError == true)
    #expect(image(of: result) == nil)
    #expect(try text(of: result).contains("nowhere is not in the diagram"))
    #expect(picturer.focuses.isEmpty)
  }

  @Test(arguments: [("note-1", "a note"), ("web--api", "an arrow")])
  func `a note or an arrow is refused: focus takes boxes, groups and Mermaid blocks`(
    id: String,
    sort: String,
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "get_picture",
      arguments: ["diagram": "shop", "focus": [.string(id)]],
    )

    #expect(result.isError == true)
    #expect(try text(of: result).contains(
      "\(id) is \(sort), and focus takes boxes, groups and Mermaid blocks",
    ))
  }

  @Test
  func `an empty diagram answers with a sentence, not a picture`() async throws {
    let project = try project(holding: Diagram(title: "Blank", direction: .down), as: "blank")
    let picturer = MockDiagramPicturer(byteCount: 100)
    let runner = makeRunner(project: project.url, picturer: picturer)

    let result = try await runner.run(toolName: "get_picture", arguments: ["diagram": "blank"])

    #expect(result.isError != true)
    #expect(image(of: result) == nil)
    #expect(try text(of: result).contains("blank is empty"))
    #expect(picturer.focuses.isEmpty)
  }

  @Test(arguments: [(4_000_000, true), (4_000_001, false)])
  func `a picture over 4,000,000 bytes is refused, suggesting a focus`(
    byteCount: Int,
    isSent: Bool,
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(
      project: project.url,
      picturer: MockDiagramPicturer(byteCount: byteCount),
    )

    let result = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])

    #expect((image(of: result) != nil) == isSent)
    #expect((result.isError == true) == !isSent)
    if !isSent {
      #expect(try text(of: result).contains("focus"))
      #expect(try text(of: result).contains("4000001 bytes"))
    }
  }

  @Test
  func `a picture that cannot be drawn is told with a sentence`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, picturer: MockDiagramPicturer(byteCount: nil))

    let result = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])

    #expect(result.isError == true)
    #expect(try text(of: result).contains("could not be drawn"))
  }

  @Test
  func `a diagram with no file is refused, naming open_diagram`() async throws {
    let project = try TemporaryFolder()
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "get_picture", arguments: ["diagram": "plan"])

    #expect(result.isError == true)
    #expect(try text(of: result).contains("open_diagram"))
  }

  @Test
  func `the diagram pictured is the one this reader has now seen`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let seen = MockSeenDiagrams()
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "shop", "show": false],
    )
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.setTitle("Shop v2")])
    }

    _ = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])

    let file = diagramFile("shop", in: project.url)
    #expect(try seen.seenDiagram(for: file)?.diagram == savedDiagram("shop", in: project.url))
  }

  /// The red, green and blue of the top-left pixel of the PNG in the base64 text.
  private func cornerPixel(ofBase64 text: String) throws -> [UInt8] {
    let png = try #require(Data(base64Encoded: text))
    let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
    let picture = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    var pixel: [UInt8] = [0, 0, 0, 0]
    try pixel.withUnsafeMutableBytes { buffer in
      let context = try #require(CGContext(
        data: buffer.baseAddress,
        width: 1,
        height: 1,
        bitsPerComponent: 8,
        bytesPerRow: 4,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
      ))
      context.draw(
        picture,
        in: CGRect(x: 0, y: 1 - picture.height, width: picture.width, height: picture.height),
      )
    }
    return Array(pixel.prefix(3))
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
