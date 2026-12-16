import Foundation
import Testing
@testable import AgentMCP

/// Runs harmless stand-ins for `/usr/bin/open`, so no app is ever opened.
struct SystemDiagramShowerTests {
  private let file = URL(fileURLWithPath: "/projects/shop/diagrams/plan.diagram")

  @Test
  func `the system's open command is asked to show the file in the background`() {
    #expect(SystemDiagramShower().executable.path == "/usr/bin/open")
    #expect(SystemDiagramShower.arguments(for: file) == ["-g", file.path])
  }

  @Test
  func `the command is given the file in the background, reading and writing nothing`(
  ) async throws {
    let folder = try TemporaryFolder()
    let recorder = try makeRecorder(in: folder.url)
    let shower = SystemDiagramShower(executable: recorder)

    try await shower.show(file)

    let record = try String(
      contentsOf: folder.url.appending(path: "record"),
      encoding: .utf8,
    )
    #expect(record == """
    argument -g
    argument \(file.path)
    input null
    output null

    """)
  }

  @Test
  func `a command that succeeds shows the file`() async throws {
    let shower = SystemDiagramShower(executable: URL(fileURLWithPath: "/usr/bin/true"))

    try await shower.show(file)
  }

  @Test
  func `a command that fails reports its status`() async {
    let shower = SystemDiagramShower(executable: URL(fileURLWithPath: "/usr/bin/false"))

    await #expect(throws: DiagramShowingError.failed(status: 1)) {
      try await shower.show(file)
    }
  }

  @Test
  func `a command that cannot start says so`() async throws {
    let shower = SystemDiagramShower(executable: URL(fileURLWithPath: "/nonexistent/open"))

    let error = try await #require(throws: DiagramShowingError.self) {
      try await shower.show(file)
    }

    guard case .couldNotStart = error else {
      Issue.record("expected couldNotStart, got \(error)")
      return
    }
  }

  /// A stand-in for open that writes, into the file `record` beside it, each argument it was
  /// given and whether its input and output are the null device.
  private func makeRecorder(in folder: URL) throws -> URL {
    let script = folder.appending(path: "open")
    try Data("""
    #!/bin/sh
    record="$(dirname "$0")/record"
    for argument in "$@"; do echo "argument $argument" >> "$record"; done
    input=other; output=other
    if [ /dev/fd/0 -ef /dev/null ]; then input=null; fi
    if [ /dev/fd/1 -ef /dev/null ]; then output=null; fi
    echo "input $input" >> "$record"
    echo "output $output" >> "$record"

    """.utf8).write(to: script)
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: script.path)
    return script
  }
}
