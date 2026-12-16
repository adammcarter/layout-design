/// The YAML block a Mermaid text may open with, between a first line of `---` and the next
/// line that is the same `---`, read only as far as is needed to tell whether YAML would find
/// an anchor or an alias in it.
///
/// As in Mermaid, only a line feed or a carriage return ends a line, the first filled line
/// after the opening belongs to the block even when it is `---`, and a closing line is the
/// opening's indent, `---` and nothing after it but what JavaScript's `\s` matches. The block
/// is taken generously: blank lines may come before it, a block that never closes runs to the
/// end of the text, and quotes and comments are not looked at.
struct MermaidFrontMatter {
  private static let dashes: [Unicode.Scalar] = ["-", "-", "-"]

  /// The block's lines, without its `---` lines.
  let lines: [ArraySlice<Unicode.Scalar>]

  /// The front matter `source` opens with, or nil when it opens with none.
  init?(in source: String) {
    let scalars = Array(source.unicodeScalars)
    let all = scalars.split(
      omittingEmptySubsequences: false,
      whereSeparator: MermaidYAMLReferences.isLineBreak,
    )
    guard let opening = all.firstIndex(where: Self.isFilled) else {
      return nil
    }

    let indent = Array(all[opening].prefix(while: MermaidYAMLReferences.isLooseSpace))
    guard all[opening].dropFirst(indent.count).starts(with: Self.dashes) else {
      return nil
    }

    let afterOpening = all[(opening + 1)...]
    guard let first = afterOpening.firstIndex(where: Self.isFilled) else {
      lines = []
      return
    }

    let body = all[first...]
    let closing = body.dropFirst().firstIndex { line in
      line.starts(with: indent) && Self.isClosing(line.dropFirst(indent.count))
    }
    lines = Array(body[..<(closing ?? body.endIndex)])
  }

  /// Whether any line holds a `&` or `*` that starts a word and is followed by a name.
  var usesAnchorsOrAliases: Bool {
    lines.contains(where: MermaidYAMLReferences.holdsAnchorOrAlias)
  }

  /// Whether the line, its indent taken off, is `---` and nothing more but what JavaScript
  /// calls a space.
  private static func isClosing(_ line: ArraySlice<Unicode.Scalar>) -> Bool {
    line.starts(with: dashes) && line.dropFirst(3)
      .allSatisfy(MermaidYAMLReferences.isJavaScriptSpace)
  }

  private static func isFilled(_ line: ArraySlice<Unicode.Scalar>) -> Bool {
    !line.allSatisfy(MermaidYAMLReferences.isLooseSpace)
  }
}
