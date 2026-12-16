import CoreDiagram
import CoreGeometry
import Foundation
import ImageIO
import MCP
import MermaidRender
import Testing
@testable import AgentMCP

/// get_picture draws each Mermaid block with Mermaid, once per text for the server's life, and
/// hands the painter what came of it.
struct AgentToolRunnerGetPictureBlockTests {
  @Test
  func `a write that lands while a block is drawn is never told as the person's`() async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let renderer = ReenteringRenderer()
    let runner = makeRunner(project: project.url, seen: MockSeenDiagrams(), renderer: renderer)
    _ = try await runner.run(toolName: "open_diagram", arguments: [
      "diagram": "shop", "show": false,
    ])
    await renderer.use(runner)

    let picture = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])
    let changes = try await runner.run(toolName: "get_changes", arguments: ["diagram": "shop"])

    #expect(picture.isError != true)
    #expect(try !text(of: picture).contains("The person changed"))
    #expect(picture.content.count == 2)
    #expect(try text(of: changes) == "Nothing new from the person in shop since you last looked.")
  }

  @Test
  func `each Mermaid block is handed to the painter as Mermaid drew it, for a light canvas`(
  ) async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let picturer = MockDiagramPicturer(byteCount: 100)
    let renderer = MockMermaidRenderer()
    let runner = makeRunner(project: project.url, picturer: picturer, renderer: renderer)

    let result = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])

    #expect(result.isError != true)
    #expect(try picturer
      .blockPictures == [[identifier("checkout-calls"): .drawn(pdf: renderer.pdf)]])
    #expect(renderer.appearances == [.light])
  }

  @Test
  func `a block Mermaid cannot draw is painted as failed, with Mermaid's message`() async throws {
    let broken = "sequenceDiagram\n  Web->>"
    let diagram = try shopDiagram().applying([.addFigure(mermaidBlock("calls", source: broken))])
    let project = try project(holding: diagram, as: "shop")
    let picturer = MockDiagramPicturer(byteCount: 100)
    let renderer = MockMermaidRenderer(failures: [broken: .cannotDraw(message: "Parse error")])
    let runner = makeRunner(project: project.url, picturer: picturer, renderer: renderer)

    let result = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])

    #expect(result.isError != true)
    #expect(try picturer.blockPictures == [[
      identifier("calls"): .failed("Mermaid cannot draw this text: Parse error"),
    ]])
  }

  @Test
  func `a figure in another notation is painted as failed with a sentence, never rendered`(
  ) async throws {
    var sketch = try mermaidBlock("sketch")
    sketch.notation = try FigureNotation(validating: "plantuml")
    let project = try project(holding: shopDiagram().applying([.addFigure(sketch)]), as: "shop")
    let picturer = MockDiagramPicturer(byteCount: 100)
    let renderer = MockMermaidRenderer()
    let runner = makeRunner(project: project.url, picturer: picturer, renderer: renderer)

    _ = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])

    #expect(try picturer.blockPictures == [[
      identifier("sketch"): .failed("This block is written in plantuml, which is not drawn here."),
    ]])
    #expect(renderer.sources.isEmpty)
  }

  @Test
  func `each text is rendered once for the server's life, drawn or refused`() async throws {
    let broken = "sequenceDiagram\n  Web->>"
    let diagram = try shopWithBlock().applying([.addFigure(mermaidBlock("bad", source: broken))])
    let project = try project(holding: diagram, as: "shop")
    let renderer = MockMermaidRenderer(failures: [broken: .cannotDraw(message: "Parse error")])
    let runner = makeRunner(
      project: project.url,
      picturer: MockDiagramPicturer(byteCount: 100),
      renderer: renderer,
    )

    _ = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])
    _ = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])
    _ = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "id": "checkout-calls", "source": .string(sequenceText),
    ])

    #expect(renderer.sources == [sequenceText, broken])
  }

  @Test(arguments: [MermaidRenderError.timedOut, .tooLarge])
  func `a text that takes too long or draws too large is not drawn again`(
    failure: MermaidRenderError,
  ) async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let renderer = MockMermaidRenderer(failures: [sequenceText: failure])
    let picturer = MockDiagramPicturer(byteCount: 100)
    let runner = makeRunner(project: project.url, picturer: picturer, renderer: renderer)

    _ = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])
    _ = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])

    #expect(renderer.sources == [sequenceText])
    #expect(try picturer.blockPictures.last == [
      identifier("checkout-calls"): .failed(#require(failure.errorDescription)),
    ])
  }

  @Test(arguments: [
    MermaidRenderError.libraryMissing,
    .webViewFailed(reason: "The page stopped."),
    .cancelled,
    .paused,
  ])
  func `a failure that may pass is tried again next time`(
    failure: MermaidRenderError,
  ) async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let renderer = MockMermaidRenderer(failures: [sequenceText: failure])
    let picturer = MockDiagramPicturer(byteCount: 100)
    let runner = makeRunner(project: project.url, picturer: picturer, renderer: renderer)

    _ = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])
    _ = try await runner.run(toolName: "get_picture", arguments: ["diagram": "shop"])

    #expect(renderer.sources == [sequenceText, sequenceText])
    #expect(try picturer.blockPictures.first == [
      identifier("checkout-calls"): .failed(#require(failure.errorDescription)),
    ])
  }

  /// Drawing in one call stops starting blocks once 20 seconds have passed; the block drawing
  /// then finishes, and every block not started is painted as not drawn, and counted.
  @Test
  func `blocks not started within the drawing budget are painted as not drawn, and counted`(
  ) async throws {
    let texts = (1 ... 5).map { index in
      "sequenceDiagram\n  A->>B: step \(index)"
    }
    let diagram = try Diagram(title: "Flows", direction: .down).applying(
      texts.enumerated().map { index, text in
        try .addFigure(mermaidBlock("b\(index + 1)", source: text))
      },
    )
    let project = try project(holding: diagram, as: "flows")
    let clock = SteppingClock()
    let renderer = SlowMermaidRenderer(clock: clock, step: .seconds(8))
    let picturer = MockDiagramPicturer(byteCount: 100)
    let runner = makeRunner(
      project: project.url,
      picturer: picturer,
      renderer: renderer,
      clock: clock,
    )

    let result = try await runner.run(toolName: "get_picture", arguments: ["diagram": "flows"])

    let notDrawn = BlockPicture.failed("Not drawn: this picture ran out of time.")
    #expect(result.isError != true)
    #expect(renderer.drawer.sources == Array(texts.prefix(3)))
    #expect(try picturer.blockPictures == [[
      identifier("b1"): .drawn(pdf: renderer.drawer.pdf),
      identifier("b2"): .drawn(pdf: renderer.drawer.pdf),
      identifier("b3"): .drawn(pdf: renderer.drawer.pdf),
      identifier("b4"): notDrawn,
      identifier("b5"): notDrawn,
    ]])
    #expect(try text(of: result) == """
    The whole of flows, 10 by 20 pixels. 2 Mermaid blocks were not drawn: this picture ran out \
    of time; ask again to draw them.
    """)
    #expect(AgentToolRunner.drawingBudget == .seconds(20))
  }

  /// A text whose answer is kept costs no time, so it is shown even once the budget is spent.
  @Test
  func `a kept answer is shown even after the drawing budget is spent`() async throws {
    let slow = "sequenceDiagram\n  A->>B: slow"
    let diagram = try Diagram(title: "Flows", direction: .down).applying([
      .addFigure(mermaidBlock("first", source: slow)),
      .addFigure(mermaidBlock("kept")),
    ])
    let project = try project(holding: diagram, as: "flows")
    let clock = SteppingClock()
    let renderer = SlowMermaidRenderer(clock: clock, step: .seconds(30))
    let picturer = MockDiagramPicturer(byteCount: 100)
    let runner = makeRunner(
      project: project.url,
      picturer: picturer,
      renderer: renderer,
      clock: clock,
    )
    _ = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "flows", "id": "kept", "source": .string(sequenceText),
    ])

    let result = try await runner.run(toolName: "get_picture", arguments: ["diagram": "flows"])

    #expect(renderer.drawer.sources == [sequenceText, slow])
    #expect(try picturer.blockPictures == [[
      identifier("first"): .drawn(pdf: renderer.drawer.pdf),
      identifier("kept"): .drawn(pdf: renderer.drawer.pdf),
    ]])
    #expect(try text(of: result) == "The whole of flows, 10 by 20 pixels.")
  }

  @Test
  func `the answers kept are bounded, the oldest going first`() async throws {
    let other = "sequenceDiagram\n  A->>B: other"
    let diagram = try Diagram(title: "Flows", direction: .down).applying([
      .addFigure(mermaidBlock("one")),
      .addFigure(mermaidBlock("two", source: other)),
    ])
    let project = try project(holding: diagram, as: "flows")
    let renderer = MockMermaidRenderer()
    let runner = makeRunner(
      project: project.url,
      picturer: MockDiagramPicturer(byteCount: 100),
      renderer: renderer,
      mermaidAnswers: MermaidAnswerCache(entryLimit: 1, byteLimit: 1_000_000),
    )

    _ = try await runner.run(toolName: "get_picture", arguments: ["diagram": "flows"])
    _ = try await runner.run(toolName: "get_picture", arguments: ["diagram": "flows"])

    #expect(renderer.sources == [sequenceText, other, sequenceText, other])
  }

  @Test
  func `a focus takes a Mermaid block's id`() async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let picturer = MockDiagramPicturer(byteCount: 100)
    let runner = makeRunner(project: project.url, picturer: picturer)

    let result = try await runner.run(toolName: "get_picture", arguments: [
      "diagram": "shop", "focus": ["checkout-calls"],
    ])

    #expect(result.isError != true)
    #expect(try picturer.focuses == [[identifier("checkout-calls")]])
    #expect(try text(of: result) == "Part of shop round checkout-calls, 10 by 20 pixels.")
  }

  @Test
  func `a diagram of Mermaid blocks alone is pictured, not called empty`() async throws {
    let diagram = try Diagram(title: "Flows", direction: .down).applying([
      .addFigure(mermaidBlock("calls")),
    ])
    let project = try project(holding: diagram, as: "flows")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "get_picture", arguments: ["diagram": "flows"])

    #expect(result.isError != true)
    #expect(image(of: result) != nil)
  }

  @Test
  func `a block's picture is painted inside its card`() async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "get_picture", arguments: [
      "diagram": "shop", "focus": ["checkout-calls"],
    ])

    let middle = try middlePixel(ofBase64: #require(image(of: result)).data)
    #expect(middle[0] < 40 && middle[1] < 40 && middle[2] > 215, "\(middle)")
  }

  /// The red, green and blue of the pixel in the middle of the PNG in the base64 text.
  private func middlePixel(ofBase64 text: String) throws -> [UInt8] {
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
        in: CGRect(
          x: -(picture.width / 2),
          y: -(picture.height / 2),
          width: picture.width,
          height: picture.height,
        ),
      )
    }
    return Array(pixel.prefix(3))
  }
}
