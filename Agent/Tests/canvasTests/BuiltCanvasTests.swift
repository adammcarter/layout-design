import AgentMCP
import Foundation
import MCP
import Testing

/// Launches the built `canvas` and speaks JSON-RPC to it over its real standard input and
/// output: the one test that proves the framing is right and stdout carries frames only. The
/// project is a fresh folder and the call asks not to show, so nothing on the Mac is touched.
struct BuiltCanvasTests {
  /// The tools the built canvas serves, in order, as they come over the wire.
  private let servedNames: [Value] = [
    "open_diagram", "list_diagrams", "get_diagram", "set_diagram", "add_nodes", "update_node",
    "add_edges", "update_edge", "add_note", "remove_items", "set_mermaid", "get_changes",
    "close_diagram", "get_picture",
  ]

  private typealias Lines = AsyncLineSequence<FileHandle.AsyncBytes>.AsyncIterator

  @Test(.timeLimit(.minutes(1)))
  func `the built canvas answers initialize, tools/list and a call over real stdio`() async throws {
    let binary = Bundle(for: BundleMarker.self).bundleURL
      .deletingLastPathComponent()
      .appending(path: "canvas")
    try #require(
      FileManager.default.isExecutableFile(atPath: binary.path),
      "No built canvas at \(binary.path)",
    )
    let project = FileManager.default.temporaryDirectory
      .appending(path: "BuiltCanvasTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
    defer {
      try? FileManager.default.removeItem(at: project)
    }

    let input = Pipe()
    let output = Pipe()
    let process = try launch(binary, project: project, input: input, output: output)
    defer {
      process.terminate()
    }
    var lines = output.fileHandleForReading.bytes.lines.makeAsyncIterator()

    try send(
      1,
      "initialize",
      [
        "protocolVersion": "2025-06-18",
        "capabilities": [:],
        "clientInfo": ["name": "BuiltCanvasTests", "version": "1"],
      ],
      to: input,
    )
    let initialized = try await result(of: 1, from: &lines)
    try send(notification: "notifications/initialized", to: input)
    try send(2, "tools/list", [:], to: input)
    let listed = try await result(of: 2, from: &lines)
    try send(
      3,
      "tools/call",
      ["name": "open_diagram", "arguments": ["diagram": "wire", "show": false]],
      to: input,
    )
    let called = try await result(of: 3, from: &lines)

    let names = listed["tools"]?.arrayValue?.compactMap { tool in tool.objectValue?["name"] }
    #expect(initialized["serverInfo"]?.objectValue?["version"] == .string(AgentMCPServer.version))
    #expect(names == servedNames)
    #expect(called["isError"] != .bool(true))
    #expect(FileManager.default.fileExists(
      atPath: project.appending(path: "diagrams/wire.diagram").path,
    ))
  }

  @Test(.timeLimit(.minutes(1)))
  func `the built hook tells the person's edit once, on stdout, and exits cleanly`(
  ) async throws {
    let binary = try builtCanvas()
    let project = FileManager.default.temporaryDirectory
      .appending(path: "BuiltCanvasTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
    defer {
      try? FileManager.default.removeItem(at: project)
    }

    let input = Pipe()
    let output = Pipe()
    let server = try launch(binary, project: project, input: input, output: output)
    defer {
      server.terminate()
    }
    var lines = output.fileHandleForReading.bytes.lines.makeAsyncIterator()
    try send(
      1,
      "initialize",
      [
        "protocolVersion": "2025-06-18",
        "capabilities": [:],
        "clientInfo": ["name": "BuiltCanvasTests", "version": "1"],
      ],
      to: input,
    )
    _ = try await result(of: 1, from: &lines)
    try send(notification: "notifications/initialized", to: input)
    try send(
      2,
      "tools/call",
      ["name": "open_diagram", "arguments": ["diagram": "wire", "show": false]],
      to: input,
    )
    _ = try await result(of: 2, from: &lines)
    let file = project.appending(path: "diagrams/wire.diagram")
    let saved = try String(contentsOf: file, encoding: .utf8)
    try saved.replacingOccurrences(of: "\"title\" : \"wire\"", with: "\"title\" : \"Wire v2\"")
      .write(to: file, atomically: true, encoding: .utf8)

    let first = try runHook(binary, project: project)
    let second = try runHook(binary, project: project)

    #expect(first.status == 0)
    #expect(first.output == """
    The person changed wire since you last looked:
    - retitled the diagram "wire" to "Wire v2"
    Do not list these back to the person; act on one only if it changes your work.

    """)
    #expect(second.status == 0)
    #expect(second.output.isEmpty)
  }

  /// The watcher's input is the null device, which ends at once, so a watcher that stopped at
  /// the end of its input would be gone while the reader's process still runs.
  @Test(.timeLimit(.minutes(1)))
  func `the built watcher ignores its input and stops cleanly once the reader's process ends`(
  ) throws {
    let binary = try builtCanvas()
    let project = FileManager.default.temporaryDirectory
      .appending(path: "BuiltCanvasTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
    defer {
      try? FileManager.default.removeItem(at: project)
    }

    let reader = Process()
    reader.executableURL = URL(fileURLWithPath: "/bin/sleep")
    reader.arguments = ["3"]
    try reader.run()
    defer {
      reader.terminate()
    }
    var variables = environment(project: project)
    variables["CANVAS_READER"] = nil
    variables["CLAUDE_PID"] = String(reader.processIdentifier)

    let output = Pipe()
    let process = Process()
    process.executableURL = binary
    process.arguments = ["watch"]
    process.environment = variables
    process.standardInput = FileHandle.nullDevice
    process.standardOutput = output
    process.standardError = FileHandle.nullDevice
    try process.run()
    defer {
      process.terminate()
    }
    let printed = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()

    #expect(process.terminationStatus == 0)
    #expect(printed.isEmpty)
    #expect(kill(reader.processIdentifier, 0) == -1, "the watcher stopped while the reader ran")
  }

  /// The built canvas beside this test bundle.
  private func builtCanvas() throws -> URL {
    let binary = Bundle(for: BundleMarker.self).bundleURL
      .deletingLastPathComponent()
      .appending(path: "canvas")
    try #require(
      FileManager.default.isExecutableFile(atPath: binary.path),
      "No built canvas at \(binary.path)",
    )
    return binary
  }

  /// The environment every launch shares: the project, and a state folder and reader of its
  /// own, so nothing is kept in the person's caches folder.
  private func environment(project: URL) -> [String: String] {
    [
      "CLAUDE_PROJECT_DIR": project.path,
      "CANVAS_STATE_DIR": project.appending(path: ".state").path,
      "CANVAS_READER": "built-canvas-tests",
    ]
  }

  /// Runs `canvas hook prompt` once with a hook's JSON on its input, and gives its exit status
  /// and everything it printed.
  private func runHook(
    _ binary: URL,
    project: URL,
  ) throws -> (status: Int32, output: String) {
    let input = Pipe()
    let output = Pipe()
    let process = Process()
    process.executableURL = binary
    process.arguments = ["hook", "prompt"]
    process.environment = environment(project: project)
    process.standardInput = input
    process.standardOutput = output
    process.standardError = FileHandle.nullDevice
    try process.run()
    try input.fileHandleForWriting.write(contentsOf: Data(#"{"session_id":"s","cwd":"/"}"#.utf8))
    try input.fileHandleForWriting.close()
    let printed = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return (process.terminationStatus, String(bytes: printed, encoding: .utf8) ?? "")
  }

  /// Starts `canvas mcp` in the project, reading the input pipe and writing the output one.
  private func launch(
    _ binary: URL,
    project: URL,
    input: Pipe,
    output: Pipe,
  ) throws -> Process {
    let process = Process()
    process.executableURL = binary
    process.arguments = ["mcp"]
    process.environment = environment(project: project)
    process.standardInput = input
    process.standardOutput = output
    process.standardError = FileHandle.nullDevice
    try process.run()
    return process
  }

  private func send(
    _ identifier: Int,
    _ method: String,
    _ parameters: Value,
    to input: Pipe,
  ) throws {
    try write([
      "jsonrpc": "2.0",
      "id": .int(identifier),
      "method": .string(method),
      "params": parameters,
    ], to: input)
  }

  private func send(
    notification method: String,
    to input: Pipe,
  ) throws {
    try write(["jsonrpc": "2.0", "method": .string(method)], to: input)
  }

  private func write(
    _ message: Value,
    to input: Pipe,
  ) throws {
    let frame = try JSONEncoder().encode(message) + Data("\n".utf8)
    try input.fileHandleForWriting.write(contentsOf: frame)
  }

  /// The next line of output, which must be a JSON-RPC answer to the request, and its result.
  private func result(
    of identifier: Int,
    from lines: inout Lines,
  ) async throws -> [String: Value] {
    let line = try #require(try await lines.next(), "canvas closed its output")
    let message = try JSONDecoder().decode(Value.self, from: Data(line.utf8))
    let fields = try #require(message.objectValue, "Not a JSON-RPC frame: \(line)")
    #expect(fields["jsonrpc"] == "2.0")
    #expect(fields["id"] == .int(identifier))
    return try #require(fields["result"]?.objectValue, "No result in \(line)")
  }
}

/// A class in this test bundle, to find the bundle, and the built products beside it.
private final class BundleMarker {}
