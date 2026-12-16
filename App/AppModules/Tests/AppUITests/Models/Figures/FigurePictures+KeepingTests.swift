import CoreDiagram
import MermaidRender
import Testing
@testable import AppUI
@testable import CanvasRender

/// What a window's pictures keep and what they let go: a render no card wants any more is
/// cancelled, every render goes with the model, and answers are kept only for the texts shown
/// now and a few recent others.
@MainActor
struct FigurePicturesKeepingTests {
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

  @Test
  func `a render for a text no card shows any more is cancelled, and asked again when shown`(
  ) async throws {
    let pictures = model()
    let figure = try MermaidSample.figure("f", source: "graph TD; first")
    var changed = figure
    changed.source = "graph TD; second"
    pictures.show([figure], appearance: .light)
    let first = try #require(pictures.rendering("graph TD; first", appearance: .light))

    pictures.show([changed], appearance: .light)
    let isCancelled = first.isCancelled
    try renderer.answer("graph TD; first", with: .success(MermaidSample.picture(width: 120)))
    await first.value
    pictures.show([figure], appearance: .light)

    #expect(isCancelled)
    #expect(pictures.pictures[figure.id] == .pending)
    let again = try #require(pictures.rendering("graph TD; first", appearance: .light))
    #expect(again != first)
  }

  @Test
  func `a render another card still wants is not cancelled`() async throws {
    let pictures = model()
    let first = try MermaidSample.figure("first")
    let second = try MermaidSample.figure("second")
    let drawn = try MermaidSample.picture()
    pictures.show([first, second], appearance: .light)

    let render = try #require(pictures.rendering(first.source, appearance: .light))

    pictures.show([second], appearance: .light)
    try await answer(second.source, with: .success(drawn), in: pictures)

    #expect(!render.isCancelled)
    #expect(pictures.pictures[second.id] == .drawn(drawn.pdf))
  }

  @Test
  func `letting go of a window's pictures cancels the renders it asked for`() async throws {
    var pictures: FigurePictures? = model()
    let figure = try MermaidSample.figure("f")
    pictures?.show([figure], appearance: .light)
    let render = try #require(pictures?.rendering(figure.source, appearance: .light))

    pictures = nil
    let isCancelled = render.isCancelled
    try renderer.answer(figure.source, with: .success(MermaidSample.picture()))
    await render.value

    #expect(isCancelled)
  }

  @Test
  func `answers are kept for the texts shown now and the most recent others, no more`(
  ) async throws {
    let pictures = model()
    let shown = try MermaidSample.figure("shown", source: "graph TD; shown")
    let others = try (0 ... FigurePictures.keptOtherAnswers + 1).map { index in
      try MermaidSample.figure("other-\(index)", source: "graph TD; other \(index)")
    }
    pictures.show([shown], appearance: .light)
    try await answer(shown.source, with: .success(MermaidSample.picture()), in: pictures)
    for other in others {
      pictures.show([shown, other], appearance: .light)
      try await answer(other.source, with: .success(MermaidSample.picture()), in: pictures)
    }

    let oldest = try #require(others.first)
    let newest = try #require(others.last)
    pictures.show([shown, oldest, newest], appearance: .light)

    #expect(FigurePictures.keptOtherAnswers == 8)
    #expect(pictures.rendering(shown.source, appearance: .light) == nil)
    #expect(pictures.rendering(newest.source, appearance: .light) == nil)
    #expect(pictures.rendering(oldest.source, appearance: .light) != nil)
    #expect(pictures.pictures[oldest.id] == .pending)
  }
}
