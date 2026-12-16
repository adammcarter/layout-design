import AgentPresence
import DiagramFiles
import Foundation
import MCP
import MermaidRender

/// The MCP server over the diagram tools, built in the library so a test can run it without a
/// process. `AgentMCPServer().run()` is the whole body of `canvas mcp`.
public struct AgentMCPServer: Sendable {
  /// The server's version: the one place the tool writes it. `initialize` serves it, and
  /// `canvas --version` reports it. It is the app's version (`MARKETING_VERSION`), the same
  /// string; `BuiltAppTests` and `scripts/package-app` refuse a difference.
  public static let version = "1.0.0"

  static let name = "canvas"
  static let title = "Diagram canvas"
  static let instructions = """
  Draws diagrams of boxes, groups, arrows and notes in .diagram files that a person sees, and \
  may be editing at the same time, in the Mac app. Call open_diagram first with a short name \
  such as checkout-flow; it makes the diagram when it is new, and the other tools need it. \
  list_diagrams names the ones there are. Draw a first draft in one call with set_diagram, \
  then change it with add_nodes, update_node, add_edges, update_edge, add_note and \
  remove_items, which keep everything else. Describe items in words and never send positions \
  or sizes: the app places new items beside what is drawn and never moves what is already \
  there. Read a diagram with get_diagram before changing something the person may have \
  touched. When the person has changed a diagram you opened since you last looked, the next \
  answer about it (a write, a read, a picture, or opening it again) says what they changed, \
  and get_changes gives the same short summary; each edit is told once, and their edits \
  may also arrive with their next message. \
  set_diagram is refused while they have edits you have not seen: call get_changes first. \
  close_diagram stops the news about a diagram until open_diagram opens it again. For what \
  boxes and arrows cannot say (a sequence of calls, a state machine, a data model), add a \
  Mermaid block with set_mermaid: Mermaid text drawn as one card beside the boxes, never wired \
  to them, and never used for architecture. When Mermaid cannot draw the text, the call is \
  refused with its message: fix the text and send it again. To see how a diagram looks, call \
  get_picture: a PNG of the whole diagram, or of the boxes, groups and blocks in focus; read \
  its ids and words with get_diagram, not from the picture. A refused call changes nothing and \
  says how to fix it.
  """

  private let runner: AgentToolRunner

  /// Tells the app who is here and what they do; nil sends nothing.
  private let presence: PresenceReporter?

  /// How long a tool waits for an app holding a diagram's file to answer.
  static let deadline = Duration.seconds(10)

  /// Creates a server that reaches the project's diagram files through file coordination and
  /// shows a file with the system's `open` command, and that tells the app through the Mac's
  /// distributed notifications who is here. The project is `CLAUDE_PROJECT_DIR`, or else the
  /// working directory.
  ///
  /// - Parameter reader: The reader's id, the same for the session's server, hook and watcher;
  ///   what it has seen of each diagram is kept under it.
  public init(reader: String) {
    self.init(runner: AgentToolRunner(
      files: CoordinatedDiagramFile(deadline: Self.deadline),
      folders: FileSystemFolderMaker(),
      lister: FileSystemFolderLister(),
      shower: SystemDiagramShower(),
      seen: SeenDiagramFolder(
        reader: reader,
        root: SeenDiagramFolder.root(variables: ProcessInfo.processInfo.environment),
      ),
      picturer: ScenePictureDrawer(),
      renderer: LazyMermaidRenderer {
        MermaidRenderer()
      },
      project: .current,
    ), presence: PresenceReporter(sender: DistributedPresenceChannel()))
  }

  init(
    runner: AgentToolRunner,
    presence: PresenceReporter? = nil,
  ) {
    self.runner = runner
    self.presence = presence
  }

  /// Serves MCP on standard input and output until the input ends.
  public func run() async throws {
    try await run(transport: StdioTransport())
  }

  /// Serves on the transport. A reader's id is a process id, which a later session can be
  /// given again, and the server starts once per session, so it first forgets everything that
  /// reader had seen. The agent is told present on `initialize` and leaving when the input
  /// ends.
  func run(transport: any Transport) async throws {
    runner.seen.forgetAll()
    let server = await makeServer()
    let presence = presence
    try await server.start(transport: transport) { client, _ in
      await presence?.connect(client)
    }
    await server.waitUntilCompleted()
    await presence?.leave()
  }

  /// The server with its handlers, not yet started.
  func makeServer() async -> Server {
    let server = Server(
      name: Self.name,
      version: Self.version,
      title: Self.title,
      instructions: Self.instructions,
      capabilities: .init(tools: .init(listChanged: false)),
    )

    await server.withMethodHandler(ListTools.self) { _ in
      .init(tools: AgentToolCatalogue.tools)
    }

    let runner = runner
    let presence = presence
    await server.withMethodHandler(CallTool.self) { parameters in
      let call = PresenceCall(
        tool: parameters.name,
        arguments: parameters.arguments,
        project: runner.project,
      )
      await presence?.begin(call)
      do {
        let result = try await runner.run(
          toolName: parameters.name,
          arguments: parameters.arguments,
        )
        await presence?.end(call, succeeded: result.isError != true)
        return result
      } catch {
        await presence?.end(call, succeeded: false)
        throw error
      }
    }
    return server
  }
}
