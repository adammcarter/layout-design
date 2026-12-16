/// The shape data in a Mermaid text, `@{ ... }` blocks that flowcharts, sequence diagrams and
/// kanban boards read as YAML, read only as far as is needed to tell whether YAML would find an
/// anchor or an alias in it.
///
/// A block runs from each `@{`, wherever it stands, to the first `}` after it that is outside
/// double quotes, or to the end of the text: as far as the flowchart and kanban readers take
/// it, and never shorter than the sequence reader, which stops at the first `}`. Blocks that
/// overlap are scanned as one.
struct MermaidShapeData {
  /// The scalars of every block, without their `@{`.
  let blocks: [ArraySlice<Unicode.Scalar>]

  /// The shape data in `source`, found in one pass.
  init(in source: String) {
    let scalars = Array(source.unicodeScalars)
    let ends = Self.blockEnds(in: scalars)

    var blocks: [Range<Int>] = []
    for index in scalars.indices.dropLast()
      where scalars[index] == "@" && scalars[index + 1] == "{"
    {
      let start = index + 2
      let end = ends[start]
      if let last = blocks.last, start <= last.upperBound {
        blocks[blocks.count - 1] = last.lowerBound ..< max(last.upperBound, end)
      } else {
        blocks.append(start ..< end)
      }
    }
    self.blocks = blocks.map { scalars[$0] }
  }

  /// Whether any block holds a `&` or `*` that starts a word and is followed by a name.
  var usesAnchorsOrAliases: Bool {
    blocks.contains(where: MermaidYAMLReferences.holdsAnchorOrAlias)
  }

  /// For each place in the text, where a block starting there ends: the first `}` from there
  /// with an even number of double quotes between, or the text's end. Worked out backwards,
  /// keeping the next `}` after each count of quotes, odd and even.
  private static func blockEnds(in scalars: [Unicode.Scalar]) -> [Int] {
    var quotesBefore = [Int](repeating: 0, count: scalars.count + 1)
    for (index, scalar) in scalars.enumerated() {
      quotesBefore[index + 1] = quotesBefore[index] + (scalar == "\"" ? 1 : 0)
    }

    var ends = [Int](repeating: scalars.count, count: scalars.count + 1)
    var nextBrace = [scalars.count, scalars.count]
    for index in scalars.indices.reversed() {
      if scalars[index] == "}" {
        nextBrace[quotesBefore[index] % 2] = index
      }
      ends[index] = nextBrace[quotesBefore[index] % 2]
    }
    return ends
  }
}
