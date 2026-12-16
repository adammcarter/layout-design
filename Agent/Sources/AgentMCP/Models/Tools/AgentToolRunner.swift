import CanvasRender
import CoreDiagram
import DiagramFiles
import Foundation
import MCP
import MermaidRender

/// Runs one tool call: checks its arguments against the tool's own schema, does the work
/// through Shared, and answers. A malformed call throws the JSON-RPC error; a tool that ran
/// and could not do the thing answers with `isError` and a sentence naming the fix. An actor,
/// so calls take turns at the files.
actor AgentToolRunner {
  let files: any DiagramFileReading & DiagramFileUpdating
  let folders: any FolderMaking
  let lister: any FolderListing
  let shower: any DiagramShowing
  let seen: any SeenDiagramStoring
  let picturer: any DiagramPicturing
  let renderer: any MermaidRendering
  let project: ProjectEnvironment
  /// How long has passed on the runner's clock since it was made.
  let elapsed: @Sendable () -> Duration
  let measurer = CoreTextMeasurer()

  /// What the person changed, told by the writes of the call being answered.
  private var news: [String] = []

  /// What Mermaid made of each text asked for so far, kept within the cache's bounds: a
  /// picture, Mermaid's refusal of the text, a time-out or a picture too large. A failure that
  /// may pass, such as a missing library or drawing paused, is not kept.
  var renderedMermaid: MermaidAnswerCache

  init(
    files: sending any DiagramFileReading & DiagramFileUpdating,
    folders: any FolderMaking,
    lister: any FolderListing,
    shower: any DiagramShowing,
    seen: any SeenDiagramStoring,
    picturer: any DiagramPicturing,
    renderer: any MermaidRendering,
    project: ProjectEnvironment,
    clock: any Clock<Duration> = ContinuousClock(),
    mermaidAnswers: MermaidAnswerCache = MermaidAnswerCache(),
  ) {
    elapsed = Self.stopwatch(clock)
    renderedMermaid = mermaidAnswers
    self.files = files
    self.folders = folders
    self.lister = lister
    self.shower = shower
    self.seen = seen
    self.picturer = picturer
    self.renderer = renderer
    self.project = project
  }

  func run(
    toolName: String,
    arguments: [String: Value]?,
  ) async throws(MCPError) -> CallTool.Result {
    guard let tool = ToolChoice(toolName) else {
      let known = AgentToolCatalogue.tools.map(\.name).joined(separator: ", ")
      throw .invalidParams("Unknown tool: \(toolName). This server has \(known).")
    }

    let given = arguments ?? [:]
    do throws(ArgumentViolation) {
      try ArgumentCheck.check(given, against: tool.inputSchema)
    } catch {
      throw .invalidParams("\(toolName): \(error.message)")
    }

    news = []
    do throws(AgentToolError) {
      let reply = try await reply(to: tool, ToolArguments(values: given))
      let told = news
      news = []
      let picture = reply.png.map { png in
        Tool.Content.image(
          data: png.base64EncodedString(),
          mimeType: "image/png",
          annotations: nil,
          _meta: nil,
        )
      }
      let texts = if picture == nil || told.isEmpty {
        [([reply.text] + told).joined(separator: "\n")]
      } else {
        [reply.text, told.joined(separator: "\n")]
      }
      return CallTool.Result(content: [picture].compactMap(\.self) + texts.map(Self.content))
    } catch {
      news = []
      return CallTool.Result(content: [Self.content(error.sentence)], isError: true)
    }
  }

  /// Reads the diagram of the name from its file.
  func readDiagram(named name: DiagramName) throws(AgentToolError) -> Diagram {
    do throws(DiagramFileAccessError) {
      return try files.readDiagram(at: project.fileURL(for: name))
    } catch {
      throw AgentToolError(diagram: name, access: error)
    }
  }

  /// Updates the diagram of the name in its file, in one coordinated access.
  ///
  /// When this reader has seen the diagram, what the person changed since then is the
  /// difference between that and the diagram as read inside the update, which holds even an
  /// edit the app saved only because of this update. If it is noticeable, the answer tells it;
  /// either way the diagram as written is then the one seen, so the agent's own write never
  /// comes back as news, and the person's edit is told once.
  func updateDiagram(
    named name: DiagramName,
    startingFrom start: Diagram?,
    by change: (Diagram) throws -> Diagram,
  ) throws(AgentToolError) -> DiagramFileUpdate {
    let file = project.fileURL(for: name)
    let seenBefore = seen.seenDiagram(for: file)
    let update: DiagramFileUpdate
    do throws(DiagramFileAccessError) {
      update = try files.updateDiagram(
        at: file,
        startingFrom: start,
        by: change,
      )
    } catch {
      throw AgentToolError(diagram: name, access: error)
    }

    if let seenBefore {
      tellPersonChanges(
        in: name,
        since: seenBefore.diagram,
        now: update.before,
        seenAs: update.after,
      )
    }
    return update
  }

  /// What the person changed, as told so far in the call being answered, taken out of the
  /// runner so a call that waits keeps it as its own: another call may run while it waits.
  func takeNews() -> [String] {
    let told = news
    news = []
    return told
  }

  /// Records the diagram of the name as this reader has now seen it.
  func markSeen(
    _ diagram: Diagram,
    named name: DiagramName,
  ) {
    seen.markSeen(diagram, in: project.fileURL(for: name), summary: nil)
  }

  /// Records the diagram of the name as this reader has now seen it, having read it whole;
  /// when this reader saw it before, first tells what the person changed since, if it is
  /// noticeable.
  func markRead(
    _ diagram: Diagram,
    named name: DiagramName,
  ) {
    if let seenBefore = seen.seenDiagram(for: project.fileURL(for: name)) {
      tellPersonChanges(in: name, since: seenBefore.diagram, now: diagram, seenAs: diagram)
    } else {
      markSeen(diagram, named: name)
    }
  }

  /// Tells what the person changed between the diagram this reader saw and the diagram as it
  /// is now, when it is noticeable, in a line and a summary added to the answer; then marks
  /// the diagram seen as it will be once this call is done.
  func tellPersonChanges(
    in name: DiagramName,
    since seenDiagram: Diagram,
    now: Diagram,
    seenAs done: Diagram,
  ) {
    let file = project.fileURL(for: name)
    let lines = ChangeSummary.lines(from: seenDiagram, to: now)
    guard !lines.isEmpty else {
      seen.markSeen(done, in: file, summary: nil)
      return
    }

    let summary = ChangeSummary.text(lines)
    news.append("The person changed \(name.rawValue) since you last looked (now marked seen):")
    news.append(summary)
    seen.markSeen(done, in: file, summary: summary)
  }

  private func reply(
    to tool: ToolChoice,
    _ arguments: ToolArguments,
  ) async throws(AgentToolError) -> ToolReply {
    switch tool {
    case let .drawing(name):
      try await ToolReply(text: answer(name, arguments))
    case .mermaid(.setMermaid):
      try await ToolReply(text: setMermaid(arguments))
    case .news(.getChanges):
      try ToolReply(text: getChanges(arguments))
    case .news(.closeDiagram):
      try ToolReply(text: closeDiagram(arguments))
    case .picture(.getPicture):
      try await getPicture(arguments)
    }
  }

  private func answer(
    _ name: AgentToolName,
    _ arguments: ToolArguments,
  ) async throws(AgentToolError) -> String {
    switch name {
    case .openDiagram:
      try await openDiagram(arguments)
    case .listDiagrams:
      try listDiagrams()
    case .getDiagram:
      try getDiagram(arguments)
    case .setDiagram:
      try setDiagram(arguments)
    case .addNodes:
      try addNodes(arguments)
    case .updateNode:
      try updateNode(arguments)
    case .addEdges:
      try addEdges(arguments)
    case .updateEdge:
      try updateEdge(arguments)
    case .addNote:
      try addNote(arguments)
    case .removeItems:
      try removeItems(arguments)
    }
  }

  /// How long has passed on `clock` since this was called.
  private static func stopwatch(_ clock: some Clock<Duration>) -> @Sendable () -> Duration {
    let start = clock.now
    return {
      start.duration(to: clock.now)
    }
  }

  private static func content(_ text: String) -> Tool.Content {
    .text(text: text, annotations: nil, _meta: nil)
  }
}

/// A tool the catalogue serves, by its name.
private enum ToolChoice {
  case drawing(AgentToolName)
  case mermaid(MermaidToolName)
  case news(NewsToolName)
  case picture(PictureToolName)

  init?(_ toolName: String) {
    if let name = AgentToolName(rawValue: toolName) {
      self = .drawing(name)
    } else if let name = MermaidToolName(rawValue: toolName) {
      self = .mermaid(name)
    } else if let name = NewsToolName(rawValue: toolName) {
      self = .news(name)
    } else if let name = PictureToolName(rawValue: toolName) {
      self = .picture(name)
    } else {
      return nil
    }
  }

  /// The schema a call's arguments are checked against.
  var inputSchema: Value {
    switch self {
    case let .drawing(name):
      AgentToolCatalogue.tool(for: name).inputSchema
    case let .mermaid(name):
      AgentToolCatalogue.tool(for: name).inputSchema
    case let .news(name):
      AgentToolCatalogue.tool(for: name).inputSchema
    case let .picture(name):
      AgentToolCatalogue.tool(for: name).inputSchema
    }
  }
}
