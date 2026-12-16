import CoreDiagram
import CoreGeometry
import CorePresets
import DiagramFiles
import MCP
import MermaidRender
import Testing
@testable import AgentMCP

/// A harness may escape the characters of markup before the agent reads them, so no sentence
/// or news line the tool writes uses an arrow made of them, or any of them: it says "to".
struct PlainWordsTests {
  /// Every kind of news line, from changes to each part of each sort of item.
  @Test(arguments: [
    "diagram and boxes", "arrows and notes", "blocks and places", "removals", "past the cap",
  ])
  func `no news line uses a markup character`(changes: String) throws {
    let (seen, now) = try Self.diagrams(for: changes)

    let lines = ChangeSummary.lines(from: seen, to: now)

    #expect(!lines.isEmpty)
    for line in lines {
      #expect(!Self.hasMarkup(line), "\(line)")
    }
  }

  /// Every sentence a refused or failed call answers with, and the advice after the news.
  @Test(arguments: try sentences())
  func `no sentence the tool answers with uses a markup character`(sentence: String) {
    #expect(!Self.hasMarkup(sentence), "\(sentence)")
  }

  /// Every tool's answer, with the person's edits told in one of them.
  @Test
  func `no tool answer uses a markup character`() async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let runner = makeRunner(project: project.url)
    let calls: [(String, [String: Value])] = [
      ("open_diagram", ["diagram": "shop", "show": false]),
      ("list_diagrams", [:]),
      ("add_nodes", ["diagram": "shop", "nodes": [["kind": "queue", "name": "Jobs"]]]),
      ("add_edges", ["diagram": "shop", "edges": [["from": "api", "to": "jobs", "kind": "plain"]]]),
      ("update_node", ["diagram": "shop", "id": "api", "name": "Orders API"]),
      ("update_edge", ["diagram": "shop", "id": "web--api", "label": "calls"]),
      ("add_note", ["diagram": "shop", "text": "Busy?", "about": "web"]),
      ("set_mermaid", ["diagram": "shop", "id": "checkout-calls", "source": .string(sequenceText)]),
      ("remove_items", ["diagram": "shop", "ids": ["jobs", "ghost"]]),
      ("update_node", ["diagram": "shop", "id": "checkout-calls", "name": "Calls"]),
      ("get_picture", ["diagram": "shop"]),
      ("get_changes", ["diagram": "shop"]),
      ("close_diagram", ["diagram": "shop"]),
      ("get_changes", ["diagram": "shop"]),
    ]

    var answers: [String] = []
    for (index, call) in calls.enumerated() {
      if index == 4 {
        try personEdits("shop", in: project.url) { diagram in
          try changingShape("web", in: diagram) { web in
            web.title = "Shop page"
            ShapePreset.person.apply(to: &web)
          }
        }
      }
      let result = try await runner.run(toolName: call.0, arguments: call.1)
      answers += Self.texts(of: result)
    }

    #expect(answers.count >= calls.count)
    #expect(answers.contains { answer in
      answer.contains("Shop page")
    })
    for answer in answers {
      #expect(!Self.hasMarkup(answer), "\(answer)")
    }
  }

  private static func hasMarkup(_ text: String) -> Bool {
    text.contains { character in
      character == "<" || character == ">" || character == "&"
    }
  }

  private static func texts(of result: CallTool.Result) -> [String] {
    result.content.compactMap { content -> String? in
      guard case let .text(text, _, _) = content else {
        return nil
      }

      return text
    }
  }

  /// The diagram seen and the diagram now, for a named set of changes.
  private static func diagrams(for changes: String) throws -> (Diagram, Diagram) {
    let shop = try shopDiagram()
    switch changes {
    case "diagram and boxes":
      return try (shop, boxChanges(to: shop))
    case "arrows and notes":
      return try (shop, arrowAndNoteChanges(to: shop))
    case "blocks and places":
      let seen = try shop.applying([
        .addFigure(mermaidBlock("calls", title: "Calls")),
        .addFigure(mermaidBlock("rows", title: "Rows")),
        .addFigure(mermaidBlock("states")),
      ])
      var calls = try #require(seen.figures.first)
      calls.title = "Payment calls"
      calls.notation = try FigureNotation(validating: "plantuml")
      calls.source = "text"
      var rows = try #require(seen.figures.dropFirst().first)
      rows.title = "Tables"
      let now = try seen.applying([
        .changeFigure(calls),
        .changeFigure(rows),
        .remove(identifier("states")),
        .addFigure(mermaidBlock("model", title: "Model")),
        .move(identifier("web"), to: DiagramPosition(
          point: Point(x: 300, y: 40),
          isPlacedByPerson: true,
        )),
        .resize(identifier("shop"), to: Size(width: 500, height: 400)),
        .reorder(identifier("web"), place: 0),
      ])
      return (seen, now)
    case "removals":
      return try (shop, shop.applying([.remove(identifier("api")), .remove(identifier("shop"))]))
    default:
      let edits = try (1 ... 20).map { index in
        try DiagramEdit.addShape(ShapePreset.service.makeShape(
          id: identifier("box-\(index)"),
          title: "",
          subtitle: "",
          detail: "",
          container: nil,
        ))
      }
      return try (shop, shop.applying(edits))
    }
  }

  private static func boxChanges(to shop: Diagram) throws -> Diagram {
    let box = try ShapePreset.rectangle.makeShape(
      id: identifier("box"),
      title: "Box",
      subtitle: "",
      detail: "",
      container: nil,
    )
    var now = try shop.applying([.setTitle("Shop v2"), .setDirection(.right), .addShape(box)])
    now = try changingShape("api", in: now) { api in
      api.title = "Gateway"
      api.subtitle = "Go"
      api.detail = "Takes orders"
      api.container = nil
      ShapePreset.datastore.apply(to: &api)
      BadgePreset.new.apply(to: &api)
    }
    now = try changingShape("web", in: now) { web in
      web.title = "Web app"
    }
    return try changingShape("box", in: now) { box in
      ColorName.red.apply(to: &box)
    }
  }

  private static func arrowAndNoteChanges(to shop: Diagram) throws -> Diagram {
    var now = try shop.applying([.addShape(ShapePreset.queue.makeShape(
      id: identifier("jobs"),
      title: "Jobs",
      subtitle: "",
      detail: "",
      container: nil,
    ))])
    var call = try #require(now.connectors.first)
    call.to = try identifier("jobs")
    call.label = "calls"
    call.subtitle = "HTTPS"
    ConnectorPreset.plain.apply(to: &call)
    ConnectorEnds.both.apply(to: &call)
    BadgePreset.changed.apply(to: &call)
    var note = try #require(now.notes.first)
    note.text = "Hot"
    note.pinnedTo = try identifier("web")
    now = try now.applying([
      .changeConnector(call),
      .changeNote(note),
      .addConnector(ConnectorPreset.data.makeConnector(
        id: identifier("jobs--web"),
        from: identifier("jobs"),
        to: identifier("web"),
        label: "rows",
        subtitle: "",
      )),
      .addNote(DiagramNote(id: identifier("note-2"), text: "Why?", pinnedTo: nil, position: nil)),
    ])
    return now
  }
}

/// One sentence of each sort the tool answers with.
private func sentences() throws -> [String] {
  let errors = try refusals() + fileAndRenderErrors() + otherErrors()
  return errors.map(\.sentence) + [DiagramNews.advice]
}

/// The core's refusals, and the refusals of nodes, arrows and items.
private func refusals() throws -> [AgentToolError] {
  let (api, web) = try (identifier("api"), identifier("web"))
  let diagramErrors: [DiagramError] = [
    .invalidIdentifier("Bad Id"), .invalidPresetName("box"), .invalidFigureNotation("uml"),
    .duplicateIdentifier(api), .connectorEndNotFound(connector: api, end: web),
    .connectorEndNotAShape(connector: api, end: web),
    .containerNotFound(shape: api, container: web),
    .containerNotAFrame(shape: api, container: web), .containerLoop(shape: api),
    .noteTargetNotFound(note: api, target: web), .noteTargetIsANote(note: api, target: web),
    .noteTargetIsAFigure(note: api, target: web), .figureSourceBlank(api),
    .figureSourceTooLong(api), .figureTitleTooLong(api), .tooManyFigures(count: 101),
    .textOnlyShapeWithoutTitle(api), .numberOutOfRange(item: api, field: .fill),
    .itemNotFound(api), .wrongSortOfItem(api), .placeOutOfRange(item: api, place: 9),
  ]
  let presetErrors: [PresetError] = [
    .unknownShapePreset("blob"), .unknownConnectorPreset("blob"), .unknownConnectorEnds("blob"),
    .unknownBadgePreset("blob"), .unknownColorName("blob"),
  ]
  let itemRefusals: [ItemRefusal] = [
    .notInDiagram(["ghost"]), .wrongSort("api", isA: .box, wanted: .arrow),
    .wrongSort("api", isA: .arrow, wanted: .box), .wrongSort("api", isA: .note, wanted: .box),
    .wrongSort("api", isA: .block, wanted: .box),
    .wrongSort("api", isA: .otherFigure, wanted: .box), .noteWithoutText,
    .notFocusable("api", isA: .note), .notAttachable("api", isA: .block),
    .notMermaid("api", notation: "plantuml"), .takenByBlock("api"),
  ]
  return diagramErrors.map(AgentToolError.editRefused)
    + presetErrors.map { error in
      AgentToolError.nodeRefused(.unknownWord(error))
    }
    + presetErrors.map { error in
      AgentToolError.edgeRefused(.unknownWord(error))
    }
    + itemRefusals.map(AgentToolError.itemRefused)
}

/// The errors of reading, writing and drawing a diagram.
private func fileAndRenderErrors() throws -> [AgentToolError] {
  let api = try identifier("api")
  let fileErrors: [DiagramFileError] = [
    .notADiagramFile, .unsupportedFormat(9), .unknownField("shapes[0].x"),
    .malformed("title"), .invalidDiagram(.itemNotFound(api)), .cannotRead("gone"),
    .cannotWrite("full"),
  ]
  let accessErrors: [DiagramFileAccessError] = [
    .noSuchFile, .unreadable("denied"), .cannotWrite("full"), .changeFailed(CancellationError()),
    .timedOut,
  ] + fileErrors.map(DiagramFileAccessError.notADiagram)
  let mermaidErrors: [MermaidRenderError] = [
    .blank, .tooLong(limit: 20000), .cannotDraw(message: "Parse error"), .libraryMissing,
    .timedOut, .webViewFailed(reason: "stopped"), .tooLarge, .cancelled, .paused,
  ]
  let name = try DiagramName(validating: "shop")
  return accessErrors.map { access in
    AgentToolError(diagram: name, access: access)
  } + mermaidErrors.map(AgentToolError.mermaidRefused)
}

/// The errors that carry no other error.
private func otherErrors() -> [AgentToolError] {
  [
    .invalidDiagramName("Shop Plan"), .cannotMakeFolder(path: "/p/diagrams", reason: "denied"),
    .cannotListFolder(path: "/p/diagrams", reason: "denied"), .unseenEdits(diagram: "shop"),
    .notOpened(diagram: "shop"), .closed(diagram: "shop"), .pictureNotDrawn(diagram: "shop"),
    .pictureTooLarge(diagram: "shop", bytes: 5_000_000), .pictureTooManyPixels(diagram: "shop"),
    .nodeRefused(.techOnPlainShape(name: "Box", kind: "rectangle")),
    .nodeRefused(.colorOnBox(name: "API", kind: "service")),
    .edgeRefused(.labelMissing(from: "web", to: "api", kind: "sync")),
    .edgeRefused(.arrowsOnTypedArrow(from: "web", to: "api", kind: "sync")),
  ]
}
