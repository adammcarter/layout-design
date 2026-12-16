import AgentPresence
import Foundation
import MCP
import Testing
@testable import AgentMCP

/// The tool's live notes, told to an in-memory channel.
@Suite(.timeLimit(.minutes(1)))
struct PresenceReporterTests {
  private let channel = InMemoryPresenceChannel()
  private let project = ProjectEnvironment(
    variables: [ProjectEnvironment.projectVariable: "/nonexistent/project"],
    workingDirectory: URL(fileURLWithPath: "/nonexistent", isDirectory: true),
  )

  private func makeReporter(clock: any Clock<Duration> = SteppingClock()) -> PresenceReporter {
    PresenceReporter(
      sender: channel,
      clock: clock,
      identifier: "agent-1",
      processIdentifier: 4242,
    )
  }

  private func call(
    _ tool: String,
    _ arguments: [String: Value],
  ) -> PresenceCall {
    PresenceCall(tool: tool, arguments: arguments, project: project)
  }

  private func shop() -> DiagramFingerprint {
    DiagramFingerprint(fileURL: URL(fileURLWithPath: "/nonexistent/project/diagrams/shop.diagram"))
  }

  @Test(arguments: [
    ("claude-code", "Claude Code", "Claude Code"),
    ("claude-code", nil, "claude-code"),
    ("  ", "  ", "An agent"),
    ("x", String(repeating: "n", count: 70), String(repeating: "n", count: 60)),
  ])
  func `connecting says here at once, named by the client's title, else its name`(
    name: String,
    title: String?,
    shown: String,
  ) async {
    let reporter = makeReporter()

    await reporter.connect(Client.Info(name: name, version: "1", title: title))

    let heard = await channel.drained()
    #expect(heard.map(\.kind) == [.here])
    #expect(heard.first?.agent.name == shown)
    #expect(heard.first?.agent.id == "agent-1")
    #expect(heard.first?.agent.processIdentifier == 4242)
    #expect(heard.first?.diagrams == [])
  }

  @Test
  func `nothing is said before the client connects`() async {
    let reporter = makeReporter()
    let adding = call("add_nodes", ["diagram": "shop", "nodes": []])

    await reporter.begin(adding)
    await reporter.end(adding, succeeded: true)
    await reporter.leave()

    #expect(await channel.drained().isEmpty)
  }

  @Test
  func `a connected tool says here again every five seconds`() async {
    let clock = CountingClock(sleeps: 2)
    let reporter = makeReporter(clock: clock)
    var heard = channel.messages().makeAsyncIterator()

    await reporter.connect(Client.Info(name: "claude-code", version: "1"))

    let first = await heard.next()
    let beat = await heard.next()
    #expect(first?.kind == .here)
    #expect(beat?.kind == .here)
    #expect(clock.durations.first == .seconds(5))
  }

  @Test
  func `opening and closing a diagram say here at once with the open diagrams`() async {
    let reporter = makeReporter()
    let opening = call("open_diagram", ["diagram": "shop"])
    let closing = call("close_diagram", ["diagram": "shop"])
    await reporter.connect(Client.Info(name: "claude-code", version: "1"))

    await reporter.begin(opening)
    await reporter.end(opening, succeeded: true)
    await reporter.begin(opening)
    await reporter.end(opening, succeeded: true)
    await reporter.begin(closing)
    await reporter.end(closing, succeeded: true)

    let heard = await channel.drained()
    #expect(heard.map(\.kind) == [.here, .here, .here])
    #expect(heard.map(\.diagrams) == [[], [shop()], []])
  }

  @Test
  func `an open that fails changes nothing and says nothing`() async {
    let reporter = makeReporter()
    let opening = call("open_diagram", ["diagram": "shop"])
    await reporter.connect(Client.Info(name: "claude-code", version: "1"))

    await reporter.begin(opening)
    await reporter.end(opening, succeeded: false)

    #expect(await channel.drained().map(\.kind) == [.here])
  }

  @Test
  func `a call on a diagram says working with its tool and items, then idle`() async throws {
    let reporter = makeReporter()
    let adding = call("add_nodes", [
      "diagram": "shop",
      "nodes": [["name": "Orders DB", "kind": "datastore", "parent": "backend"]],
    ])
    await reporter.connect(Client.Info(name: "claude-code", version: "1"))

    await reporter.begin(adding)
    await reporter.end(adding, succeeded: true)

    let heard = await channel.drained()
    #expect(heard.map(\.kind) == [.here, .working, .idle])
    let activity = try #require(heard[1].activity)
    #expect(activity.diagram == shop())
    #expect(activity.tool == "add_nodes")
    #expect(activity.items == ["backend", "orders-db"])
    #expect(heard[2].activity == nil)
  }

  @Test
  func `a call naming more items than a note holds still says working, with the first 50`(
  ) async throws {
    let reporter = makeReporter()
    let removing = call("remove_items", [
      "diagram": "shop",
      "ids": .array((0 ..< 80).map { number in .string("box-\(number)") }),
    ])
    await reporter.connect(Client.Info(name: "claude-code", version: "1"))

    await reporter.begin(removing)

    let heard = await channel.drained()
    let activity = try #require(heard.last?.activity)
    #expect(activity.items.count == 50)
    #expect(activity.items.first == "box-0")
  }

  @Test
  func `a call naming no diagram says nothing`() async {
    let reporter = makeReporter()
    let listing = call("list_diagrams", [:])
    await reporter.connect(Client.Info(name: "claude-code", version: "1"))

    await reporter.begin(listing)
    await reporter.end(listing, succeeded: true)

    #expect(await channel.drained().map(\.kind) == [.here])
  }

  @Test
  func `leaving is the last note, and the sequence only goes up`() async {
    let reporter = makeReporter()
    let opening = call("open_diagram", ["diagram": "shop"])
    let reading = call("get_diagram", ["diagram": "shop"])
    await reporter.connect(Client.Info(name: "claude-code", version: "1"))
    await reporter.begin(opening)
    await reporter.end(opening, succeeded: true)
    await reporter.begin(reading)
    await reporter.end(reading, succeeded: false)

    await reporter.leave()
    await reporter.begin(reading)
    await reporter.connect(Client.Info(name: "claude-code", version: "1"))

    let heard = await channel.drained()
    #expect(heard.map(\.kind) == [.here, .here, .working, .idle, .leaving])
    #expect(heard.map(\.sequence) == [1, 2, 3, 4, 5])
    #expect(heard.last?.diagrams == [shop()])
  }
}
