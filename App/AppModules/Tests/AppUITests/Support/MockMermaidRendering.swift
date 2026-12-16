import MermaidRender

/// A Mermaid renderer whose answers the test gives by hand: each ask waits until the test answers
/// that text in that appearance, or is answered at once when the test answered it before it was
/// asked. An ask whose task is cancelled ends at once with `cancelled`. It keeps every ask, in
/// order.
@MainActor
final class MockMermaidRendering: MermaidRendering {
  /// One ask: a text in an appearance.
  struct Ask: Hashable {
    let source: String
    let appearance: MermaidAppearance
  }

  /// Every ask, in the order the renderer was asked.
  private(set) var asks: [Ask] = []

  /// What the renderer answers: a picture or why there is none.
  typealias Answer = Result<MermaidPicture, MermaidRenderError>

  /// The answers given before they were asked for.
  private var answers: [Ask: Answer] = [:]

  /// The asks waiting for their answer, each with its own number.
  private var waiting: [Ask: [Int: CheckedContinuation<Answer, Never>]] = [:]

  private var nextWait = 0

  func render(
    _ source: String,
    appearance: MermaidAppearance,
  ) async throws(MermaidRenderError) -> MermaidPicture {
    let ask = Ask(source: source, appearance: appearance)
    asks.append(ask)
    if let answer = answers[ask] {
      return try answer.get()
    }

    nextWait += 1
    let number = nextWait
    let result = await withTaskCancellationHandler {
      await withCheckedContinuation { continuation in
        waiting[ask, default: [:]][number] = continuation
      }
    } onCancel: {
      Task { @MainActor in
        self.cancel(ask, number: number)
      }
    }
    return try result.get()
  }

  /// Answers the text in the appearance: every ask waiting for it now, else the next one.
  func answer(
    _ source: String,
    appearance: MermaidAppearance = .light,
    with result: Answer,
  ) {
    let ask = Ask(source: source, appearance: appearance)
    guard let continuations = waiting.removeValue(forKey: ask), !continuations.isEmpty else {
      answers[ask] = result
      return
    }

    for continuation in continuations.values {
      continuation.resume(returning: result)
    }
  }

  /// How many times the text was asked for in the appearance.
  func count(
    of source: String,
    appearance: MermaidAppearance = .light,
  ) -> Int {
    let ask = Ask(source: source, appearance: appearance)
    return asks.filter { $0 == ask }.count
  }

  private func cancel(
    _ ask: Ask,
    number: Int,
  ) {
    guard let continuation = waiting[ask]?.removeValue(forKey: number) else {
      return
    }
    continuation.resume(returning: .failure(.cancelled))
  }
}
