import Testing
@testable import AgentMCP

/// Titles and names from the file are quoted in news lines so they can neither end the line nor
/// close their quotes early, and are cut short.
struct ChangeSummaryQuotedTests {
  /// Quoted file text can neither end a line nor close its quotes early.
  @Test(arguments: [
    ("a\"b", "\"ab\""),
    ("line one\nline two", "\"line one line two\""),
    ("a\r\nb\u{2028}c\u{85}d", "\"a b c d\""),
    ("`x` and 'y' and “z”", "\"x and y and z\""),
    ("", "\"\""),
  ])
  func `quoted text loses its line breaks and quotes`(
    text: String,
    expected: String,
  ) {
    #expect(ChangeSummary.quoted(text) == expected)
  }

  /// The cut counts UTF-16 units, so one character carrying thousands of combining marks
  /// cannot carry a payload.
  @Test(arguments: [
    "a" + String(repeating: "\u{301}", count: 30000),
    String(repeating: "😀", count: 30),
    String(repeating: "x", count: 41),
  ])
  func `quoted text is cut at 40 UTF-16 units`(text: String) {
    let quoted = ChangeSummary.quoted(text)

    #expect(quoted.utf16.count <= 42)
    #expect(quoted.hasSuffix("…\""))
  }
}
