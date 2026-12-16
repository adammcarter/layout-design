import CanvasRender
import CoreDiagram
import CorePresets
import Foundation
import MermaidRender
import Observation

/// The pictures one window shows on its figures' cards, by figure id, for the canvas to paint.
///
/// A Mermaid figure is pending until the renderer answers, then shows the picture, or the
/// sentence that says why there is none; a figure in any other notation shows a plain sentence
/// and is never asked for. Each answer is kept by its text and appearance, so the same text on
/// two cards, shown again after an undo, a reload or a change of appearance back, is asked for
/// once; a text that takes too long to draw is kept too, and only a failure that may pass next
/// time (a web view that failed, or drawing paused after repeated time-outs) is asked for again
/// when the figures are next shown. Answers are kept for every text shown now and the
/// `keptOtherAnswers` most recent others. A figure whose text or appearance changes keeps its
/// picture until the new one is ready. A render no card wants any more is cancelled, and every
/// render is cancelled when the model goes with its window. Each drawn picture is made once,
/// when its answer comes, and kept. Showing a picture changes nothing in the diagram.
@MainActor
@Observable
final class FigurePictures {
  /// Each figure's picture, by its id.
  private(set) var pictures: [ItemIdentifier: FigurePicture] = [:]

  @ObservationIgnored
  private let renderer: any MermaidRendering

  /// How many answers are kept for texts no card shows, beside those every card shows now.
  static let keptOtherAnswers = 8

  /// Every answer kept, by what it was drawn from.
  @ObservationIgnored
  private var answers: [FigurePictureKey: FigurePicture] = [:]

  /// What each kept answer was drawn from, the one used longest ago first.
  @ObservationIgnored
  private var answerOrder: [FigurePictureKey] = []

  /// The renders asked for and not yet answered, by what they draw.
  @ObservationIgnored
  private var renders: [FigurePictureKey: Task<Void, Never>] = [:]

  /// What each Mermaid figure shown wants its picture drawn from.
  @ObservationIgnored
  private var wanted: [ItemIdentifier: FigurePictureKey] = [:]

  /// Pictures drawn by the renderer.
  init(renderer: any MermaidRendering) {
    self.renderer = renderer
  }

  isolated deinit {
    for render in renders.values {
      render.cancel()
    }
  }

  /// What the renders not yet answered draw.
  var renderingKeys: [FigurePictureKey] {
    Array(renders.keys)
  }

  /// Shows the figures in the appearance: each takes the answer kept for its text, else keeps
  /// what it showed, or is pending, while its text is asked for. A figure not among them loses
  /// its picture.
  func show(
    _ figures: [DiagramFigure],
    appearance: MermaidAppearance,
  ) {
    var shown: [ItemIdentifier: FigurePicture] = [:]
    var wanting: [ItemIdentifier: FigurePictureKey] = [:]
    for figure in figures {
      guard FigurePreset(describing: figure) == .mermaid else {
        shown[figure.id] = .failed(Self.unknownNotation(figure.notation))
        continue
      }

      let key = FigurePictureKey(source: figure.source, appearance: appearance)
      wanting[figure.id] = key
      if let answer = answers[key] {
        shown[figure.id] = answer
        markUsed(key)
      } else {
        shown[figure.id] = pictures[figure.id] ?? .pending
        ask(for: key)
      }
    }

    wanted = wanting
    cancelUnwantedRenders()
    forgetOldAnswers()
    if shown != pictures {
      pictures = shown
    }
  }

  /// The render under way for the text in the appearance, if any.
  func rendering(
    _ source: String,
    appearance: MermaidAppearance,
  ) -> Task<Void, Never>? {
    renders[FigurePictureKey(source: source, appearance: appearance)]
  }

  /// The sentence a figure in a notation the app does not draw shows.
  static func unknownNotation(_ notation: FigureNotation) -> String {
    "The app cannot draw a picture written in \(notation.rawValue)."
  }

  /// Asks the renderer for the picture, unless it is already being drawn.
  private func ask(for key: FigurePictureKey) {
    guard renders[key] == nil else {
      return
    }

    let renderer = renderer
    renders[key] = Task { [weak self] in
      let picture: FigurePicture
      var isLasting = true
      do throws(MermaidRenderError) {
        let answer = try await renderer.render(key.source, appearance: key.appearance)
        picture = .drawn(answer.pdf)
      } catch {
        picture = .failed(error.errorDescription ?? "Mermaid could not draw this text.")
        isLasting = !Self.mayPass(error)
      }
      guard !Task.isCancelled else {
        return
      }
      self?.take(picture, for: key, isLasting: isLasting)
    }
  }

  /// Takes the renderer's answer: kept, when it would be the same next time, and shown on every
  /// figure that still wants it.
  private func take(
    _ picture: FigurePicture,
    for key: FigurePictureKey,
    isLasting: Bool,
  ) {
    renders[key] = nil
    if isLasting {
      answers[key] = picture
      markUsed(key)
      forgetOldAnswers()
    }
    for (figure, wanting) in wanted where wanting == key {
      pictures[figure] = picture
    }
  }

  /// Cancels every render no figure shown wants any more.
  private func cancelUnwantedRenders() {
    let wantedKeys = Set(wanted.values)
    for (key, render) in renders where !wantedKeys.contains(key) {
      render.cancel()
      renders[key] = nil
    }
  }

  private func markUsed(_ key: FigurePictureKey) {
    answerOrder.removeAll { kept in
      kept == key
    }
    answerOrder.append(key)
  }

  /// Forgets the answers for texts no figure shows, past the most recent `keptOtherAnswers`.
  private func forgetOldAnswers() {
    let wantedKeys = Set(wanted.values)
    let others = answerOrder.filter { key in
      !wantedKeys.contains(key)
    }
    let forgotten = Set(others.dropLast(Self.keptOtherAnswers))
    guard !forgotten.isEmpty else {
      return
    }
    answerOrder.removeAll { kept in
      forgotten.contains(kept)
    }
    for key in forgotten {
      answers[key] = nil
    }
  }

  /// Whether asking again may give another answer.
  private static func mayPass(_ error: MermaidRenderError) -> Bool {
    switch error {
    case .webViewFailed, .cancelled, .paused:
      true
    case .blank, .tooLong, .cannotDraw, .libraryMissing, .timedOut, .tooLarge:
      false
    }
  }
}
