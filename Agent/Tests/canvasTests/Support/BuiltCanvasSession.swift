import Foundation
import MCP
import Testing

/// The built `canvas mcp`, started in a fresh project folder and spoken to over its real
/// standard input and output. Every line it prints must be a JSON-RPC frame.
final class BuiltCanvasSession {
  /// The project folder the server works in; removed by `close()`.
  let project: URL

  private let process = Process()
  private let input = Pipe()
  private var lines: AsyncLineSequence<FileHandle.AsyncBytes>.AsyncIterator
  private var nextIdentifier = 1

  /// Starts the binary as `canvas mcp` in a new project folder, with its own state folder and
  /// reader, so nothing is kept in the person's caches.
  init(binary: URL) throws {
    project = FileManager.default.temporaryDirectory
      .appending(path: "BuiltCanvasTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)

    let output = Pipe()
    lines = output.fileHandleForReading.bytes.lines.makeAsyncIterator()
    process.executableURL = binary
    process.arguments = ["mcp"]
    process.environment = [
      "CLAUDE_PROJECT_DIR": project.path,
      "CANVAS_STATE_DIR": project.appending(path: ".state").path,
      "CANVAS_READER": "built-canvas-session",
    ]
    process.standardInput = input
    process.standardOutput = output
    process.standardError = FileHandle.nullDevice
    try process.run()
  }

  /// Says hello as a client does, and gives the server's answer.
  func initialize() async throws -> [String: Value] {
    let answer = try await request("initialize", [
      "protocolVersion": "2025-06-18",
      "capabilities": [:],
      "clientInfo": ["name": "BuiltCanvasTests", "version": "1"],
    ])
    try write(["jsonrpc": "2.0", "method": "notifications/initialized"])
    return answer
  }

  /// Calls the tool, and gives the result.
  func call(
    _ tool: String,
    _ arguments: Value,
  ) async throws -> [String: Value] {
    try await request("tools/call", ["name": .string(tool), "arguments": arguments])
  }

  /// The texts of a result's text blocks, in order.
  func texts(of result: [String: Value]) -> [String] {
    blocks(of: result).compactMap { block in
      block["type"] == "text" ? block["text"]?.stringValue : nil
    }
  }

  /// The PNG of a result's image block, if it has one.
  func png(of result: [String: Value]) -> Data? {
    blocks(of: result).lazy.compactMap { block in
      block["type"] == "image" ? block["data"]?.stringValue.flatMap { data in
        Data(base64Encoded: data)
      } : nil
    }.first
  }

  /// Stops the server and removes the project folder.
  func close() {
    process.terminate()
    try? FileManager.default.removeItem(at: project)
  }

  private func blocks(of result: [String: Value]) -> [[String: Value]] {
    result["content"]?.arrayValue?.compactMap(\.objectValue) ?? []
  }

  private func request(
    _ method: String,
    _ parameters: Value,
  ) async throws -> [String: Value] {
    let identifier = nextIdentifier
    nextIdentifier += 1
    try write([
      "jsonrpc": "2.0",
      "id": .int(identifier),
      "method": .string(method),
      "params": parameters,
    ])

    let line = try #require(try await lines.next(), "canvas closed its output")
    let message = try JSONDecoder().decode(Value.self, from: Data(line.utf8))
    let fields = try #require(message.objectValue, "Not a JSON-RPC frame: \(line)")
    #expect(fields["jsonrpc"] == "2.0")
    #expect(fields["id"] == .int(identifier))
    return try #require(fields["result"]?.objectValue, "No result in \(line)")
  }

  private func write(_ message: Value) throws {
    let frame = try JSONEncoder().encode(message) + Data("\n".utf8)
    try input.fileHandleForWriting.write(contentsOf: frame)
  }
}
