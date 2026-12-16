import Testing
@testable import MermaidRender

/// What the page says about a drawing, as the renderer takes it.
struct MermaidAnswerTests {
  @Test(arguments: [0, 1, 499, 500])
  func `a message from Mermaid is kept whole up to its limit`(length: Int) {
    let message = String(repeating: "m", count: length)

    let answer = MermaidAnswer(["ok": false, "message": message])

    guard case let .refused(kept) = answer else {
      Issue.record("expected a refusal, got \(answer)")
      return
    }
    #expect(kept == (length == 0 ? "" : message))
  }

  /// A message can quote the text it refuses, so it is cut to 500 UTF-16 units, however its
  /// characters are built.
  @Test(arguments: [
    String(repeating: "m", count: 501),
    String(repeating: "m", count: 100_000),
    "m" + String(repeating: "\u{301}", count: 30000),
    String(repeating: "😀", count: 400),
  ])
  func `a longer message is cut to 500 UTF-16 units`(message: String) {
    let answer = MermaidAnswer(["ok": false, "message": message])

    guard case let .refused(kept) = answer else {
      Issue.record("expected a refusal, got \(answer)")
      return
    }
    #expect(kept.utf16.count <= MermaidAnswer.messageLimit)
    #expect(kept.hasSuffix("…"))
    #expect(MermaidAnswer.messageLimit == 500)
  }
}
