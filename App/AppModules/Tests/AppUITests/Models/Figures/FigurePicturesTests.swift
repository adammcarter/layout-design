import CoreDiagram
import MermaidRender
import Testing
@testable import AppUI
@testable import CanvasRender

/// A window's pictures for its diagram's figures: pending until the renderer answers, then the
/// picture or why there is none; each text asked for once in each appearance; the picture shown
/// kept until its successor is ready.
@MainActor
struct FigurePicturesTests {
  private let renderer = MockMermaidRendering()

  private func model() -> FigurePictures {
    FigurePictures(renderer: renderer)
  }

  /// Answers the text in the appearance and waits until the model has taken the answer.
  private func answer(
    _ source: String,
    appearance: MermaidAppearance = .light,
    with result: Result<MermaidPicture, MermaidRenderError>,
    in pictures: FigurePictures,
  ) async throws {
    let render = try #require(pictures.rendering(source, appearance: appearance))
    renderer.answer(source, appearance: appearance, with: result)
    await render.value
  }

  private static func identifier(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  // MARK: R1

  @Test
  func `a Mermaid figure is pending until the renderer answers, then drawn`() async throws {
    let pictures = model()
    let figure = try MermaidSample.figure("f")
    let drawn = try MermaidSample.picture()

    pictures.show([figure], appearance: .light)
    #expect(pictures.pictures[figure.id] == .pending)

    try await answer(figure.source, with: .success(drawn), in: pictures)
    #expect(pictures.pictures[figure.id] == .drawn(drawn.pdf))
    #expect(renderer.asks == [.init(source: figure.source, appearance: .light)])
  }

  @Test(arguments: [
    MermaidRenderError.cannotDraw(message: "Parse error on line 1"),
    .timedOut,
    .libraryMissing,
  ])
  func `a failed render shows the error's own sentence`(error: MermaidRenderError) async throws {
    let pictures = model()
    let figure = try MermaidSample.figure("f")

    pictures.show([figure], appearance: .light)
    try await answer(figure.source, with: .failure(error), in: pictures)

    let sentence = try #require(error.errorDescription)
    #expect(pictures.pictures[figure.id] == .failed(sentence))
  }

  @Test
  func `a figure in another notation fails with a plain sentence and never asks`() throws {
    let pictures = model()
    let figure = try MermaidSample.figure("f", notation: "plantuml")

    pictures.show([figure], appearance: .light)

    #expect(pictures.pictures[figure.id] == .failed(
      "The app cannot draw a picture written in plantuml.",
    ))
    #expect(renderer.asks.isEmpty)
    #expect(pictures.rendering(figure.source, appearance: .light) == nil)
  }

  // MARK: R2

  @Test
  func `two cards with the same text ask once and show the one picture`() async throws {
    let pictures = model()
    let first = try MermaidSample.figure("first")
    let second = try MermaidSample.figure("second")
    let drawn = try MermaidSample.picture()

    pictures.show([first, second], appearance: .light)
    try await answer(first.source, with: .success(drawn), in: pictures)

    #expect(renderer.count(of: first.source) == 1)
    #expect(pictures.pictures[first.id] == .drawn(drawn.pdf))
    #expect(pictures.pictures[second.id] == .drawn(drawn.pdf))
  }

  @Test
  func `the same figures shown again ask nothing more, answered or not`() async throws {
    let pictures = model()
    let figure = try MermaidSample.figure("f")
    pictures.show([figure], appearance: .light)
    let first = try #require(pictures.rendering(figure.source, appearance: .light))
    pictures.show([figure], appearance: .light)
    #expect(pictures.rendering(figure.source, appearance: .light) == first)

    try await answer(figure.source, with: .success(MermaidSample.picture()), in: pictures)
    pictures.show([figure], appearance: .light)

    #expect(renderer.count(of: figure.source) == 1)
    #expect(pictures.rendering(figure.source, appearance: .light) == nil)
  }

  @Test
  func `undo and redo back to a text already drawn ask nothing`() async throws {
    let figure = try MermaidSample.figure("f", source: "graph TD; old")
    let stage = try await DropStage.open(DropStage.diagram(placed: true).applying([
      .addFigure(figure),
    ]))
    let live = stage.live
    let pictures = model()
    pictures.show(live.diagram.figures, appearance: .light)
    try await answer("graph TD; old", with: .success(MermaidSample.picture()), in: pictures)
    var changed = figure
    changed.source = "graph TD; new"
    live.commit([.changeFigure(changed)], as: .typing)
    pictures.show(live.diagram.figures, appearance: .light)
    let new = try MermaidSample.picture(width: 300)
    try await answer("graph TD; new", with: .success(new), in: pictures)

    LiveDiagramUndoTests.undo(live)
    pictures.show(live.diagram.figures, appearance: .light)
    LiveDiagramUndoTests.redo(live)
    pictures.show(live.diagram.figures, appearance: .light)

    #expect(pictures.renderingKeys.isEmpty)
    #expect(renderer.count(of: "graph TD; old") == 1)
    #expect(renderer.count(of: "graph TD; new") == 1)
    #expect(pictures.pictures[figure.id] == .drawn(new.pdf))
    await stage.end()
  }

  @Test
  func `a reload that changes nothing asks nothing more`() async throws {
    let figure = try MermaidSample.figure("f")
    let stage = try await DropStage.open(DropStage.diagram(placed: true).applying([
      .addFigure(figure),
    ]))
    let pictures = model()
    pictures.show(stage.live.diagram.figures, appearance: .light)
    try await answer(figure.source, with: .success(MermaidSample.picture()), in: pictures)

    try stage.reload(stage.live.diagram)
    pictures.show(stage.live.diagram.figures, appearance: .light)

    #expect(pictures.renderingKeys.isEmpty)
    #expect(renderer.count(of: figure.source) == 1)
    await stage.end()
  }

  @Test(arguments: [MermaidRenderError.webViewFailed(reason: "It stopped."), .paused])
  func `a failure that may pass asks again when the figures are next shown`(
    error: MermaidRenderError,
  ) async throws {
    let pictures = model()
    let figure = try MermaidSample.figure("f")
    pictures.show([figure], appearance: .light)
    try await answer(figure.source, with: .failure(error), in: pictures)

    pictures.show([figure], appearance: .light)

    #expect(pictures.rendering(figure.source, appearance: .light) != nil)
    #expect(try pictures.pictures[figure.id] == .failed(#require(error.errorDescription)))
  }

  @Test(arguments: [MermaidRenderError.timedOut, .tooLarge])
  func `a text that takes too long or draws too large is not asked for again`(
    error: MermaidRenderError,
  ) async throws {
    let pictures = model()
    let figure = try MermaidSample.figure("f")
    pictures.show([figure], appearance: .light)
    try await answer(figure.source, with: .failure(error), in: pictures)

    pictures.show([figure], appearance: .light)

    #expect(renderer.count(of: figure.source) == 1)
    #expect(pictures.rendering(figure.source, appearance: .light) == nil)
    #expect(try pictures.pictures[figure.id] == .failed(#require(error.errorDescription)))
  }

  @Test
  func `a text Mermaid cannot draw is not asked for again`() async throws {
    let pictures = model()
    let figure = try MermaidSample.figure("f")
    pictures.show([figure], appearance: .light)
    try await answer(
      figure.source,
      with: .failure(.cannotDraw(message: "No diagram type detected")),
      in: pictures,
    )

    pictures.show([figure], appearance: .light)

    #expect(renderer.count(of: figure.source) == 1)
    #expect(pictures.rendering(figure.source, appearance: .light) == nil)
  }

  // MARK: R3

  @Test
  func `a changed text keeps the old picture until the new one arrives, then swaps`(
  ) async throws {
    let pictures = model()
    let figure = try MermaidSample.figure("f", source: "graph TD; old")
    let old = try MermaidSample.picture()
    let new = try MermaidSample.picture(width: 300)
    pictures.show([figure], appearance: .light)
    try await answer("graph TD; old", with: .success(old), in: pictures)
    var changed = figure
    changed.source = "graph TD; new"

    pictures.show([changed], appearance: .light)
    #expect(pictures.pictures[figure.id] == .drawn(old.pdf))

    try await answer("graph TD; new", with: .success(new), in: pictures)
    #expect(pictures.pictures[figure.id] == .drawn(new.pdf))
  }

  @Test
  func `a removed figure's picture is dropped`() async throws {
    let pictures = model()
    let kept = try MermaidSample.figure("kept", source: "graph TD; kept")
    let removed = try MermaidSample.figure("removed")
    pictures.show([kept, removed], appearance: .light)
    try await answer(removed.source, with: .success(MermaidSample.picture()), in: pictures)

    pictures.show([kept], appearance: .light)

    #expect(pictures.pictures[removed.id] == nil)
    #expect(pictures.pictures[kept.id] == .pending)
  }

  // MARK: R4

  @Test
  func `a change of appearance keeps the picture shown until the other one arrives`(
  ) async throws {
    let pictures = model()
    let figure = try MermaidSample.figure("f")
    let light = try MermaidSample.picture()
    let dark = try MermaidSample.picture(width: 210)
    pictures.show([figure], appearance: .light)
    try await answer(figure.source, with: .success(light), in: pictures)

    pictures.show([figure], appearance: .dark)
    #expect(pictures.pictures[figure.id] == .drawn(light.pdf))
    try await answer(figure.source, appearance: .dark, with: .success(dark), in: pictures)
    #expect(pictures.pictures[figure.id] == .drawn(dark.pdf))

    pictures.show([figure], appearance: .light)
    #expect(pictures.pictures[figure.id] == .drawn(light.pdf))
    #expect(pictures.renderingKeys.isEmpty)
    #expect(renderer.count(of: figure.source, appearance: .light) == 1)
    #expect(renderer.count(of: figure.source, appearance: .dark) == 1)
  }

  // MARK: R5

  @Test
  func `a picture arriving changes nothing in the document, its history or its undo list`(
  ) async throws {
    let figure = try MermaidSample.figure("f")
    let stage = try await DropStage.open(DropStage.diagram(placed: true).applying([
      .addFigure(figure),
    ]))
    let live = stage.live
    let document = try #require(live.document)
    let before = live.diagram
    let saved = try stage.saved()
    let pictures = model()

    pictures.show(live.diagram.figures, appearance: .light)
    try await answer(figure.source, with: .success(MermaidSample.picture()), in: pictures)

    #expect(pictures.pictures[figure.id] != .pending)
    #expect(live.diagram == before)
    #expect(document.diagram == before)
    #expect(try stage.saved() == saved)
    #expect(live.history.undoNames.isEmpty)
    #expect(!stage.undoManager.canUndo)
    #expect(stage.undoManager.committed.isEmpty)
    await stage.end()
  }

  // MARK: R9

  @Test
  func `a drawn picture is made once and kept, whatever else is shown after it`() async throws {
    let pictures = model()
    let figure = try MermaidSample.figure("f")
    pictures.show([figure], appearance: .light)
    try await answer(figure.source, with: .success(MermaidSample.picture()), in: pictures)
    let first = try #require(pictures.pictures[figure.id])

    let other = try MermaidSample.figure("other", source: "graph LR; x")
    pictures.show([figure, other], appearance: .light)
    pictures.show([figure], appearance: .light)

    let kept = try #require(pictures.pictures[figure.id])
    #expect(try Self.isSamePage(first, kept))
  }

  /// Whether the two pictures are drawn from one parsed page, not two equal ones.
  static func isSamePage(
    _ one: FigurePicture,
    _ other: FigurePicture,
  ) throws -> Bool {
    guard case let .drawn(page) = one.content, case let .drawn(otherPage) = other.content else {
      Issue.record("\(one) or \(other) is not drawn")
      return false
    }

    return page === otherPage
  }
}
