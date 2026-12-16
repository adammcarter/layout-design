import Foundation
import Testing
@testable import AppUI

/// Whether a process is alive, asked of the kernel.
@MainActor
struct KernelProcessCheckerTests {
  @Test
  func `this process is alive`() {
    #expect(KernelProcessChecker().isAlive(ProcessInfo.processInfo.processIdentifier))
  }

  @Test
  func `a process that has ended is gone`() throws {
    let ended = Process()
    ended.executableURL = URL(fileURLWithPath: "/usr/bin/true")
    try ended.run()
    ended.waitUntilExit()

    #expect(!KernelProcessChecker().isAlive(ended.processIdentifier))
  }

  @Test(arguments: [Int32(0), -1, Int32.min])
  func `a process id that names no single process is never alive`(processIdentifier: Int32) {
    #expect(!KernelProcessChecker().isAlive(processIdentifier))
  }
}
