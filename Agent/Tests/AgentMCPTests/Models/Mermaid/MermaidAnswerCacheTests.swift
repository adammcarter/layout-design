import Foundation
import MermaidRender
import Testing
@testable import AgentMCP

/// What Mermaid made of each text, kept within a number of answers and a number of bytes, the
/// oldest going first.
struct MermaidAnswerCacheTests {
  private static func picture(bytes: Int) -> Result<MermaidPicture, MermaidRenderError> {
    .success(MermaidPicture(pdf: Data(count: bytes), width: 10, height: 10))
  }

  @Test
  func `by default it keeps 64 answers and 32 MB`() {
    let cache = MermaidAnswerCache()

    #expect(cache.entryLimit == 64)
    #expect(cache.byteLimit == 32 * 1024 * 1024)
  }

  @Test
  func `a kept answer is found by its text`() {
    var cache = MermaidAnswerCache()

    cache.keep(.failure(.timedOut), for: "a")

    #expect(cache.answer(for: "a") == .failure(.timedOut))
    #expect(cache.answer(for: "b") == nil)
  }

  @Test(arguments: [1, 2, 5])
  func `past the answer limit the oldest goes first`(limit: Int) {
    var cache = MermaidAnswerCache(entryLimit: limit, byteLimit: 1_000_000)

    for index in 0 ... limit {
      cache.keep(.failure(.timedOut), for: "text \(index)")
    }

    #expect(cache.answer(for: "text 0") == nil)
    #expect(cache.answer(for: "text \(limit)") == .failure(.timedOut))
    #expect(cache.count == limit)
  }

  /// A picture's bytes, its text's and a message's all count.
  @Test
  func `past the byte limit the oldest go until it fits`() {
    var cache = MermaidAnswerCache(entryLimit: 10, byteLimit: 1000)

    cache.keep(Self.picture(bytes: 400), for: "a")
    cache.keep(Self.picture(bytes: 400), for: "b")
    cache.keep(.failure(.cannotDraw(message: String(repeating: "m", count: 300))), for: "c")

    #expect(cache.answer(for: "a") == nil)
    #expect(cache.answer(for: "b") != nil)
    #expect(cache.answer(for: "c") != nil)
  }

  @Test
  func `an answer larger than the byte limit alone is not kept`() {
    var cache = MermaidAnswerCache(entryLimit: 10, byteLimit: 1000)
    cache.keep(Self.picture(bytes: 10), for: "a")

    cache.keep(Self.picture(bytes: 2000), for: "b")

    #expect(cache.answer(for: "b") == nil)
    #expect(cache.answer(for: "a") != nil)
  }

  @Test
  func `keeping a text again replaces its answer without counting it twice`() {
    var cache = MermaidAnswerCache(entryLimit: 2, byteLimit: 1_000_000)
    cache.keep(.failure(.timedOut), for: "a")
    cache.keep(.failure(.tooLarge), for: "b")

    cache.keep(.failure(.tooLarge), for: "a")

    #expect(cache.count == 2)
    #expect(cache.answer(for: "a") == .failure(.tooLarge))
    #expect(cache.answer(for: "b") == .failure(.tooLarge))
  }
}
