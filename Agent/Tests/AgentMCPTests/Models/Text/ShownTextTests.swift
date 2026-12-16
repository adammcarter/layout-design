import Testing
@testable import AgentMCP

/// Text from outside shown in the tool's sentences cannot end a line or close a quote, and is
/// cut to 48 UTF-16 units.
struct ShownTextTests {
  @Test(arguments: [
    ("plain", "plain"),
    ("a\"b'c`d“e”f‘g’h«i»", "abcdefghi"),
    ("one\ntwo\rthree\u{2028}four\u{85}five\u{0B}six", "one two three four five six"),
    ("", ""),
  ])
  func `line breaks become spaces and quotes go`(
    text: String,
    expected: String,
  ) {
    #expect(ShownText.excerpt(text) == expected)
  }

  @Test(arguments: [
    String(repeating: "x", count: 49),
    "x" + String(repeating: "\u{301}", count: 30000),
    String(repeating: "😀", count: 25),
  ])
  func `longer text is cut to 48 UTF-16 units, ending in an ellipsis`(text: String) {
    let shown = ShownText.excerpt(text)

    #expect(shown.utf16.count <= 48)
    #expect(shown.hasSuffix("…"))
  }

  @Test
  func `text of exactly 48 UTF-16 units is kept whole`() {
    let text = String(repeating: "x", count: 48)

    #expect(ShownText.excerpt(text) == text)
  }
}
