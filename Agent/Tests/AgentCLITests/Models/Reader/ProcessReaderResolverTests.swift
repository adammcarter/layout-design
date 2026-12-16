import Testing
@testable import AgentCLI

/// Which reader each verb works for: one id the three processes of one session share.
struct ProcessReaderResolverTests {
  @Test(arguments: [ReaderVerb.mcp, .hook, .watch])
  func `CANVAS_READER wins for every verb`(verb: ReaderVerb) {
    let resolver = ProcessReaderResolver(
      variables: ["CANVAS_READER": "test-reader", "CLAUDE_PID": "7"],
      parentProcess: 42,
    )

    #expect(resolver.reader(for: verb) == "test-reader")
  }

  @Test(arguments: [ReaderVerb.mcp, .hook])
  func `the server and the hook are the session's own process, their parent`(verb: ReaderVerb) {
    let resolver = ProcessReaderResolver(
      variables: ["CLAUDE_PID": "7", "CLAUDE_CODE_SESSION_ID": "session"],
      parentProcess: 42,
    )

    #expect(resolver.reader(for: verb) == "pid-42")
  }

  @Test
  func `the watcher runs under a shell, so it takes CLAUDE_PID before its parent`() {
    let set = ProcessReaderResolver(variables: ["CLAUDE_PID": "7"], parentProcess: 42)
    let unset = ProcessReaderResolver(variables: ["CLAUDE_PID": ""], parentProcess: 42)

    #expect(set.reader(for: .watch) == "pid-7")
    #expect(unset.reader(for: .watch) == "pid-42")
  }

  @Test
  func `the watcher watches CLAUDE_PID, else its parent`() {
    let set = ProcessReaderResolver(variables: ["CLAUDE_PID": "7"], parentProcess: 42)
    let unset = ProcessReaderResolver(variables: ["CLAUDE_PID": ""], parentProcess: 42)

    #expect(set.watchedProcess == 7)
    #expect(unset.watchedProcess == 42)
  }

  @Test(arguments: ["seven", "0", "-3"])
  func `a CLAUDE_PID that is not a process id leaves the parent watched`(value: String) {
    let resolver = ProcessReaderResolver(variables: ["CLAUDE_PID": value], parentProcess: 42)

    #expect(resolver.watchedProcess == 42)
  }

  @Test
  func `with CANVAS_READER set the reader is no process, so none is watched`() {
    let resolver = ProcessReaderResolver(
      variables: ["CANVAS_READER": "test-reader", "CLAUDE_PID": "7"],
      parentProcess: 42,
    )

    #expect(resolver.watchedProcess == nil)
  }

  @Test
  func `an empty CANVAS_READER counts as unset`() {
    let resolver = ProcessReaderResolver(variables: ["CANVAS_READER": ""], parentProcess: 42)

    #expect(resolver.reader(for: .mcp) == "pid-42")
  }
}
