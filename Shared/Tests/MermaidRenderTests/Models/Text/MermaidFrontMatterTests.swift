import Testing
@testable import MermaidRender

/// Front matter is read only as far as telling whether YAML would find an anchor or an alias in
/// it; when unsure, it says yes.
struct MermaidFrontMatterTests {
  static func withFrontMatter(_ lines: String) -> String {
    "---\n" + lines + "\n---\nflowchart LR\n  A --> B"
  }

  @Test(arguments: [
    withFrontMatter("a: &a 1\nb: *a"),
    withFrontMatter("config:\n  theme: *base"),
    withFrontMatter("- &a x"),
    withFrontMatter("list: [&a 1, *a]"),
    withFrontMatter("map: {k: *a}"),
    withFrontMatter("map: {\"k\":*a}"),
    withFrontMatter("&a key: value"),
    withFrontMatter("value: !!seq &a [1]"),
    withFrontMatter("key:\n  &a\n  [1]"),
    withFrontMatter("key:\t*a"),
    "\n  \n---\na: *a\n---\nflowchart LR\n  A --> B",
    "---\r\na: &a 1\r\n---\r\nflowchart LR",
    "---\ra: &a 1\r---\rflowchart LR",
    "---   \na: &a 1\n---  \nflowchart LR",
    "  ---\n  a: &a 1\n  ---\nflowchart LR",
    "\u{FEFF}---\na: &a 1\n---\nflowchart LR",
    "---\na: 1\nb: *a\nflowchart LR",
    "  ---\n  a: 1\n---\n  b: *a\n  ---\nflowchart LR",
    MermaidSamples.aliasBomb(levels: 8),
    "---\n---\na: &a 1\nb: *a\n---\nflowchart LR",
    "---\n\n---\na: *a\n---\nflowchart LR",
    "---\nx: y\u{2028}---\u{2028}\na: *a\n---\nflowchart LR",
    "---\nx: y\u{0085}---\u{000C}\na: *a\n---\nflowchart LR",
  ])
  func `an anchor or alias in front matter is found`(source: String) throws {
    let frontMatter = try #require(MermaidFrontMatter(in: source))

    #expect(frontMatter.usesAnchorsOrAliases)
  }

  /// The texts a review found slipping past the scan: a name that starts with a space only
  /// Swift calls one, a combining mark straight after the indicator, an anchor straight after a
  /// verbatim tag, and a closing line Mermaid does not take as one.
  @Test(arguments: [
    withFrontMatter("a0: &\u{A0}a0 [1, 1]\nconfig:\n  theme: *\u{A0}a0"),
    withFrontMatter("a0: &\u{85}a0 [1, 1]\nconfig:\n  theme: *\u{85}a0"),
    withFrontMatter("a0: &\u{301}a0 [1, 1]\nconfig:\n  theme: *\u{301}a0"),
    withFrontMatter("a0: !<tag:yaml.org,2002:seq>&a0 [1, 1]"),
    "---\nt: \"x\n---\u{85}\n y\"\na0: &a0 [1, 1]\nconfig:\n  theme: *a0\n---\nflowchart LR",
    "---\nt: \"x\n---\u{200B}\n y\"\nb: *a\n---\nflowchart LR",
  ])
  func `the review's ways past the scan are found`(source: String) throws {
    let frontMatter = try #require(MermaidFrontMatter(in: source))

    #expect(frontMatter.usesAnchorsOrAliases)
  }

  /// After the closing `---` Mermaid takes only what JavaScript's `\s` takes, so a closing
  /// line padded with any of those ends the front matter, and an alias after it is not in it.
  @Test(arguments: [
    "\t",
    "\u{0B}",
    "\u{0C}",
    " ",
    "\u{A0}",
    "\u{1680}",
    "\u{2000}",
    "\u{200A}",
    "\u{2028}",
    "\u{2029}",
    "\u{202F}",
    "\u{205F}",
    "\u{3000}",
    "\u{FEFF}",
  ])
  func `a closing line padded with what JavaScript calls a space closes the front matter`(
    padding: String,
  ) throws {
    let source = "---\ntitle: plan\n---" + padding + "\nflowchart LR\n  C --> *D"

    let frontMatter = try #require(MermaidFrontMatter(in: source))

    #expect(!frontMatter.usesAnchorsOrAliases)
  }

  @Test(arguments: [
    withFrontMatter("a: x &"),
    withFrontMatter("a: & a"),
    withFrontMatter("list: [&, *]"),
    withFrontMatter("a: x &\tb"),
    withFrontMatter("a: x &{b}"),
  ])
  func `an indicator followed by what ends a name is not an anchor or alias`(
    source: String,
  ) throws {
    let frontMatter = try #require(MermaidFrontMatter(in: source))

    #expect(!frontMatter.usesAnchorsOrAliases)
  }

  /// Quotes are not looked at, so a quoted value that starts with `&` or `*` is found too.
  @Test(arguments: [
    withFrontMatter("title: \"&a\""),
    withFrontMatter("title: '*a'"),
    withFrontMatter("title: \"x *a\""),
  ])
  func `a quoted value that starts with an ampersand or a star is found too`(
    source: String,
  ) throws {
    let frontMatter = try #require(MermaidFrontMatter(in: source))

    #expect(frontMatter.usesAnchorsOrAliases)
  }

  @Test(arguments: [
    withFrontMatter("title: R&D plan"),
    withFrontMatter("title: Q & A"),
    withFrontMatter("title: 3*4 = 12"),
    withFrontMatter("title: a * b"),
    withFrontMatter("config:\n  theme: dark"),
    withFrontMatter("title: plan") + "\n  A & B --> C\n  C --> *D",
  ])
  func `front matter without an anchor or alias is not refused`(source: String) throws {
    let frontMatter = try #require(MermaidFrontMatter(in: source))

    #expect(!frontMatter.usesAnchorsOrAliases)
  }

  @Test(arguments: [
    "flowchart LR\n  A & B --> C",
    "%%{init: {\"theme\": \"dark\"}}%%\n---\na: *a\n---\nflowchart LR",
    "flowchart LR\n---\na: *a\n---",
    "",
    "   \n  ",
  ])
  func `a text that does not open with front matter has none`(source: String) {
    #expect(MermaidFrontMatter(in: source) == nil)
  }
}
