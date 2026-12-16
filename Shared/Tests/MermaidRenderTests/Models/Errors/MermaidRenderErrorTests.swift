import Testing
@testable import MermaidRender

struct MermaidRenderErrorTests {
  @Test(arguments: [
    MermaidRenderError.blank,
    .tooLong(limit: 20000),
    .cannotDraw(message: "Parse error on line 2"),
    .libraryMissing,
    .timedOut,
    .webViewFailed(reason: "the page did not load"),
    .tooLarge,
    .cancelled,
    .paused,
  ])
  func `each error says what went wrong in a plain sentence`(error: MermaidRenderError) {
    let sentence = error.errorDescription ?? ""

    #expect(sentence.first?.isUppercase == true)
    #expect(!sentence.contains("MermaidRenderError"))
  }
}
