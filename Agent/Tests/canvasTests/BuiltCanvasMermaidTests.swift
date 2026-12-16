import CoreGraphics
import Foundation
import ImageIO
import MCP
import Testing

/// The built `canvas` draws Mermaid blocks with the library in the folder beside it, over real
/// stdio, in a fresh project, showing nothing. Drawing needs the main thread free, so a block
/// drawn here also proves nothing in `canvas mcp` blocks it.
struct BuiltCanvasMermaidTests {
  private let products = Bundle(for: MermaidBundleMarker.self).bundleURL.deletingLastPathComponent()

  private let library = "Shared_MermaidRender.bundle"

  @Test(.timeLimit(.minutes(1)))
  func `with its library beside it, the built canvas draws a block and pictures it`(
  ) async throws {
    let binary = products.appending(path: "canvas")
    try #require(FileManager.default.isExecutableFile(atPath: binary.path))
    try #require(FileManager.default.fileExists(atPath: products.appending(path: library).path))
    let session = try BuiltCanvasSession(binary: binary)
    defer {
      session.close()
    }

    _ = try await session.initialize()
    _ = try await session.call("open_diagram", ["diagram": "shop", "show": false])
    _ = try await session.call("add_nodes", [
      "diagram": "shop", "nodes": [["kind": "service", "name": "API"]],
    ])
    let added = try await session.call("set_mermaid", [
      "diagram": "shop",
      "title": "Checkout calls",
      "source": "sequenceDiagram\n  Web->>API: place order\n  API-->>Web: order id",
    ])
    let picture = try await session.call("get_picture", [
      "diagram": "shop", "focus": ["checkout-calls"],
    ])

    let saved = try savedFigure(in: session.project.appending(path: "diagrams/shop.diagram"))
    let size = try #require(saved["size"]?.objectValue)
    #expect(added["isError"] != .bool(true), "\(session.texts(of: added))")
    #expect(session.texts(of: added).first?.hasPrefix(
      "Added the Mermaid block checkout-calls to shop. Mermaid drew it,",
    ) == true)
    #expect(saved["id"] == "checkout-calls")
    #expect(number(size["width"]) >= 40)
    #expect(number(size["height"]) >= 40)
    let png = try #require(session.png(of: picture))
    #expect(try mermaidColouredPixels(in: png) > 200)
  }

  @Test(.timeLimit(.minutes(1)))
  func `without its library, the built canvas refuses set_mermaid and serves the rest`(
  ) async throws {
    let alone = FileManager.default.temporaryDirectory
      .appending(path: "BuiltCanvasAlone-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: alone, withIntermediateDirectories: true)
    defer {
      try? FileManager.default.removeItem(at: alone)
    }
    let binary = alone.appending(path: "canvas")
    try FileManager.default.copyItem(at: products.appending(path: "canvas"), to: binary)
    let session = try BuiltCanvasSession(binary: binary)
    defer {
      session.close()
    }

    _ = try await session.initialize()
    _ = try await session.call("open_diagram", ["diagram": "shop", "show": false])
    let refused = try await session.call("set_mermaid", [
      "diagram": "shop", "source": "sequenceDiagram\n  Web->>API: place order",
    ])
    let added = try await session.call("add_nodes", [
      "diagram": "shop", "nodes": [["kind": "service", "name": "API"]],
    ])

    #expect(refused["isError"] == .bool(true))
    #expect(session.texts(of: refused).first?.contains(
      "Mermaid library is missing from its install",
    ) == true)
    #expect(added["isError"] != .bool(true))
    #expect(session.texts(of: added) == ["Added 1 to shop, with these ids in order: api."])
  }

  /// A JSON number, whole or not; 0 for anything else.
  private func number(_ value: Value?) -> Double {
    switch value {
    case let .int(whole):
      Double(whole)
    case let .double(number):
      number
    default:
      0
    }
  }

  /// The first figure in the saved file, as JSON.
  private func savedFigure(in file: URL) throws -> [String: Value] {
    let saved = try JSONDecoder().decode(Value.self, from: Data(contentsOf: file))
    return try #require(saved.objectValue?["figures"]?.arrayValue?.first?.objectValue)
  }

  /// How many pixels have the blue-violet tint of Mermaid's default theme, which nothing else
  /// in a light picture of the app's own items has.
  private func mermaidColouredPixels(in png: Data) throws -> Int {
    let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
    try pixels.withUnsafeMutableBytes { buffer in
      let context = try #require(CGContext(
        data: buffer.baseAddress,
        width: image.width,
        height: image.height,
        bitsPerComponent: 8,
        bytesPerRow: image.width * 4,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
      ))
      context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    }
    return stride(from: 0, to: pixels.count, by: 4).count { start in
      Int(pixels[start + 2]) - Int(pixels[start + 1]) > 12
    }
  }
}

/// A class in this test bundle, to find the bundle, and the built products beside it.
private final class MermaidBundleMarker {}
