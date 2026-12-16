import MermaidRender

/// What Mermaid made of each text asked for, kept so a text is drawn once: at most
/// `entryLimit` answers and `byteLimit` bytes (each text, picture and message counted), the
/// oldest going first.
struct MermaidAnswerCache {
  /// The most answers kept.
  let entryLimit: Int
  /// The most bytes kept: the texts, the pictures' PDFs and the messages, in UTF-8.
  let byteLimit: Int
  private var answers: [String: (result: Result<MermaidPicture, MermaidRenderError>, bytes: Int)] =
    [:]
  private var order: [String] = []
  private var bytes = 0

  /// How many answers are kept.
  var count: Int {
    answers.count
  }

  init(
    entryLimit: Int = 64,
    byteLimit: Int = 32 * 1024 * 1024,
  ) {
    self.entryLimit = entryLimit
    self.byteLimit = byteLimit
  }

  /// The answer kept for the text, if any.
  func answer(for source: String) -> Result<MermaidPicture, MermaidRenderError>? {
    answers[source]?.result
  }

  /// Keeps the answer for the text, replacing any kept for it, then lets the oldest go until
  /// both limits hold. An answer larger than the byte limit alone is not kept.
  mutating func keep(
    _ result: Result<MermaidPicture, MermaidRenderError>,
    for source: String,
  ) {
    let size = source.utf8.count + Self.size(of: result)
    guard size <= byteLimit else {
      return
    }

    forget(source)
    answers[source] = (result, size)
    order.append(source)
    bytes += size
    while answers.count > entryLimit || bytes > byteLimit, let oldest = order.first {
      forget(oldest)
    }
  }

  private mutating func forget(_ source: String) {
    guard let kept = answers.removeValue(forKey: source) else {
      return
    }

    bytes -= kept.bytes
    order.removeAll { $0 == source }
  }

  private static func size(of result: Result<MermaidPicture, MermaidRenderError>) -> Int {
    switch result {
    case let .success(picture):
      picture.pdf.count
    case let .failure(.cannotDraw(message)):
      message.utf8.count
    case .failure:
      0
    }
  }
}
