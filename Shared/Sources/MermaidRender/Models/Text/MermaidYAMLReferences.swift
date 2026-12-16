/// Tells whether YAML would find an anchor (`&name`) or an alias (`*name`) anywhere Mermaid
/// reads a text as YAML: its front matter, and the shape data (`@{ ... }`) of flowcharts,
/// sequence diagrams and kanban boards.
///
/// Mermaid expands aliases while it parses, so a short text whose anchors name each other can
/// keep a page busy for minutes. The scan works on Unicode scalars, as the YAML parser does, and
/// errs towards finding one: quotes and comments are not looked at, and anything that may
/// start a word counts.
enum MermaidYAMLReferences {
  /// The plain sentence a text is refused with when it uses anchors or aliases.
  static let refusal = """
  YAML anchors or aliases (&name or *name, even in quotes) in front matter or in shape data \
  after @{ are not drawn; write the values out.
  """

  /// The scalars after which a `&` or `*` starts a word, besides any space and a line's start.
  private static let wordStarts: Set<Unicode.Scalar> = ["[", "{", ",", ":", "\"", "'", ">"]

  /// The scalars that end a name, as the bundled YAML parser has it; any other scalar right
  /// after a `&` or `*` starts one.
  private static let nameEnds: Set<Unicode.Scalar> = [
    "\t",
    " ",
    "\n",
    "\r",
    ",",
    "[",
    "]",
    "{",
    "}",
  ]

  /// Whether `source` uses an anchor or an alias where Mermaid reads YAML.
  static func isFound(in source: String) -> Bool {
    MermaidFrontMatter(in: source)?.usesAnchorsOrAliases == true
      || MermaidShapeData(in: source).usesAnchorsOrAliases
  }

  /// Whether the scalars hold a `&` or `*` that starts a word and is followed by a name. The
  /// first scalar is taken as a word's start, and the last as followed by nothing.
  static func holdsAnchorOrAlias(_ scalars: ArraySlice<Unicode.Scalar>) -> Bool {
    var previous: Unicode.Scalar?
    for index in scalars.indices {
      let scalar = scalars[index]
      if scalar == "&" || scalar == "*",
         previous.map(startsWord(after:)) ?? true,
         index + 1 < scalars.endIndex,
         !nameEnds.contains(scalars[index + 1])
      {
        return true
      }
      previous = scalar
    }
    return false
  }

  /// A line break as Mermaid counts it: only a line feed or a carriage return.
  static func isLineBreak(_ scalar: Unicode.Scalar) -> Bool {
    scalar == "\n" || scalar == "\r"
  }

  /// Any space Swift or JavaScript knows, the byte order mark included: the generous reading,
  /// for where taking too much as space finds more.
  static func isLooseSpace(_ scalar: Unicode.Scalar) -> Bool {
    scalar.properties.isWhitespace || isJavaScriptSpace(scalar)
  }

  /// What JavaScript's `\s` matches, and nothing else: the exact reading, for where Mermaid
  /// decides with it.
  static func isJavaScriptSpace(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar.value {
    case 0x09 ... 0x0D, 0x20, 0xA0, 0x1680, 0x2000 ... 0x200A, 0x2028, 0x2029, 0x202F, 0x205F,
         0x3000, 0xFEFF:
      true
    default:
      false
    }
  }

  private static func startsWord(after scalar: Unicode.Scalar) -> Bool {
    isLooseSpace(scalar) || wordStarts.contains(scalar)
  }
}
