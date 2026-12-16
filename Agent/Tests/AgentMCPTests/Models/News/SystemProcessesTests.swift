import Foundation
import Testing
@testable import AgentMCP

/// Whether a process still exists, asked of the system without signalling it.
struct SystemProcessesTests {
  @Test
  func `this test's own process is running`() {
    #expect(SystemProcesses().isRunning(ProcessInfo.processInfo.processIdentifier))
  }

  @Test
  func `a process this one may not signal is still running`() {
    #expect(SystemProcesses().isRunning(1))
  }

  @Test
  func `a process that has ended is not running`() throws {
    let ended = Process()
    ended.executableURL = URL(fileURLWithPath: "/usr/bin/true")
    try ended.run()
    ended.waitUntilExit()

    #expect(!SystemProcesses().isRunning(ended.processIdentifier))
  }

  @Test(arguments: [0, -1] as [Int32])
  func `a number that names no single process is not running`(process: Int32) {
    #expect(!SystemProcesses().isRunning(process))
  }
}
