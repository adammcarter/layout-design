import CoreDiagram
import DiagramFiles
import MermaidRender
import Testing
@testable import AgentMCP

struct AgentToolErrorTests {
  @Test(arguments: [
    ("invalidFigureNotation", ["\"Mer maid\"", "set_mermaid"]),
    ("figureSourceBlank", ["calls", "has no text", "source"]),
    ("figureSourceTooLong", ["calls", "20000", "smaller blocks"]),
    ("figureTitleTooLong", ["calls", "120", "shorter title"]),
    ("tooManyFigures", ["101 Mermaid blocks", "at most 100", "remove_items"]),
    (
      "noteTargetIsAFigure",
      ["note-1", "calls is a Mermaid block", "no arrow or note attaches to it", "box or arrow"],
    ),
  ])
  func `a refused figure rule says what is wrong and how to fix it`(
    rule: String,
    words: [String],
  ) throws {
    let sentence = try AgentToolError.editRefused(figureRefusal(rule)).sentence

    #expect(sentence.hasPrefix("Refused, and nothing changed"))
    for word in words {
      #expect(sentence.contains(word), "\(sentence)")
    }
  }

  @Test(arguments: [
    (MermaidRenderError.blank, ["empty", "source"]),
    (.tooLong(limit: 20000), ["longer than 20000", "smaller blocks"]),
    (.cannotDraw(message: "Parse error on line 2"), ["Parse error on line 2", "fix the text"]),
    (.libraryMissing, ["Mermaid library is missing from its install", "reinstall"]),
    (.timedOut, ["takes too long to draw", "Simplify"]),
    (.webViewFailed(reason: "The page stopped."), ["The page stopped.", "send it again"]),
    (.tooLarge, ["too large", "smaller blocks"]),
    (.cancelled, ["stopped", "send it again"]),
    (.paused, ["paused for a few minutes", "took too long", "Send it again in a few minutes"]),
  ])
  func `a text Mermaid did not draw says so, that nothing was written, and the fix`(
    error: MermaidRenderError,
    words: [String],
  ) {
    let sentence = AgentToolError.mermaidRefused(error).sentence

    #expect(sentence.hasPrefix("Refused, and nothing was written"))
    for word in words {
      #expect(sentence.contains(word), "\(sentence)")
    }
  }

  @Test
  func `a diagram that is not there names open_diagram as the fix`() throws {
    let error = try AgentToolError(diagram: DiagramName(validating: "plan"), access: .noSuchFile)

    #expect(error.sentence.contains("plan"))
    #expect(error.sentence.contains("Open it first with open_diagram"))
  }

  @Test
  func `a refusal from inside the change is taken out of the file error`() throws {
    let name = try DiagramName(validating: "plan")
    let refused = try DiagramError.duplicateIdentifier(identifier("api"))

    let edit = AgentToolError(diagram: name, access: .changeFailed(refused))
    let node = AgentToolError(
      diagram: name,
      access: .changeFailed(NodeRefusal.colorOnBox(name: "API", kind: "service")),
    )

    guard case .editRefused(refused) = edit else {
      Issue.record("expected the core's refusal, got \(edit)")
      return
    }
    guard case .nodeRefused(.colorOnBox) = node else {
      Issue.record("expected the node's refusal, got \(node)")
      return
    }
  }

  @Test
  func `an arrow's or an item's refusal from inside the change is taken out too`() throws {
    let name = try DiagramName(validating: "plan")

    let edge = AgentToolError(
      diagram: name,
      access: .changeFailed(EdgeRefusal.labelMissing(from: "a", to: "b", kind: "sync")),
    )
    let item = AgentToolError(
      diagram: name,
      access: .changeFailed(ItemRefusal.notInDiagram(["ghost"])),
    )

    #expect(edge.sentence.hasPrefix("Refused, and nothing changed"))
    #expect(edge.sentence.contains("needs a label"))
    #expect(item.sentence.hasPrefix("Refused, and nothing changed"))
    #expect(item.sentence.contains("ghost is not in the diagram"))
  }

  @Test(arguments: [
    (DiagramFileAccessError.unreadable("Permission denied"), "Permission denied"),
    (.cannotWrite("Disk full"), "Disk full"),
    (.notADiagram(.unsupportedFormat(9)), "format 9"),
  ])
  func `a file that cannot be read or saved says why`(
    access: DiagramFileAccessError,
    reason: String,
  ) throws {
    let error = try AgentToolError(diagram: DiagramName(validating: "plan"), access: access)

    #expect(error.sentence.contains(reason))
    #expect(error.sentence.contains("plan"))
  }

  @Test(arguments: [
    ("containerNotFound", "backend"),
    ("containerNotAFrame", "not a group"),
    ("duplicateIdentifier", "already used"),
    ("invalidIdentifier", "Bad Id"),
    ("textOnlyShapeWithoutTitle", "no words"),
  ])
  func `a refused edit names the rule and the ids`(
    rule: String,
    words: String,
  ) throws {
    let sentence = try AgentToolError.editRefused(refusal(rule)).sentence

    #expect(sentence.hasPrefix("Refused, and nothing changed"))
    #expect(sentence.contains(words))
    #expect(sentence.contains("api") || rule == "invalidIdentifier")
  }

  @Test
  func `an app that did not answer in time is told with what to do about it`() throws {
    let error = try AgentToolError(diagram: DiagramName(validating: "plan"), access: .timedOut)

    #expect(error.sentence.contains("did not answer"))
    #expect(error.sentence.contains("close any open sheet"))
  }

  @Test
  func `a set_diagram refused for unseen edits is taken out of the file error`() throws {
    let name = try DiagramName(validating: "plan")

    let error = AgentToolError(diagram: name, access: .changeFailed(UnseenEdits()))

    #expect(error.sentence.hasPrefix("Refused, and nothing changed"))
    #expect(error.sentence.contains("plan"))
    #expect(error.sentence.contains("get_changes"))
  }

  @Test
  func `a name that is not a slug says what a name is`() {
    let sentence = AgentToolError.invalidDiagramName("../x").sentence

    #expect(sentence.contains("\"../x\""))
    #expect(sentence.contains("checkout-flow"))
  }

  /// Text the agent sent is shown back, but cut to 48 UTF-16 units and without the quotes,
  /// backticks and line breaks that could end the sentence's own quotes or lines.
  @Test(arguments: [
    AgentToolError.editRefused(.invalidIdentifier(hostile)),
    .editRefused(.invalidPresetName(hostile)),
    .editRefused(.invalidFigureNotation(hostile)),
    .invalidDiagramName(hostile),
  ])
  func `text sent back to the agent is cut and loses quotes and line breaks`(
    error: AgentToolError,
  ) {
    let sentence = error.sentence

    #expect(sentence.contains("\"Bad Id x"), "\(sentence)")
    #expect(!sentence.contains("\n"))
    #expect(!sentence.contains("`"))
    #expect(!sentence.contains(String(repeating: "x", count: 48)))
  }

  static let hostile = "Bad \"Id\"\n`x`" + String(repeating: "x", count: 100)
}

private func refusal(_ rule: String) throws -> DiagramError {
  switch rule {
  case "containerNotFound":
    try .containerNotFound(shape: identifier("api"), container: identifier("backend"))
  case "containerNotAFrame":
    try .containerNotAFrame(shape: identifier("api"), container: identifier("db"))
  case "duplicateIdentifier":
    try .duplicateIdentifier(identifier("api"))
  case "textOnlyShapeWithoutTitle":
    try .textOnlyShapeWithoutTitle(identifier("api"))
  default:
    .invalidIdentifier("Bad Id")
  }
}

private func figureRefusal(_ rule: String) throws -> DiagramError {
  switch rule {
  case "figureSourceBlank":
    try .figureSourceBlank(identifier("calls"))
  case "figureSourceTooLong":
    try .figureSourceTooLong(identifier("calls"))
  case "figureTitleTooLong":
    try .figureTitleTooLong(identifier("calls"))
  case "tooManyFigures":
    .tooManyFigures(count: 101)
  case "noteTargetIsAFigure":
    try .noteTargetIsAFigure(note: identifier("note-1"), target: identifier("calls"))
  default:
    .invalidFigureNotation("Mer maid")
  }
}
