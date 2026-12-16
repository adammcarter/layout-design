/// Text from outside the tool (a file, or the agent's own arguments) made safe to show inside
/// one of the tool's sentences: it can neither end a line nor close the sentence's quotes, and
/// it is cut short.
enum ShownText {
  /// The longest text shown back to the agent, in UTF-16 units.
  static let limit = 48

  /// The text with each line break made a space and every quote and backtick taken out, cut to
  /// `limit` UTF-16 units, the last of them an ellipsis when it is cut. The cut falls between
  /// scalars, so one character carrying thousands of combining marks is cut too.
  static func excerpt(
    _ text: String,
    limit: Int = ShownText.limit,
  ) -> String {
    var shown = String.UnicodeScalarView()
    var previous: Unicode.Scalar?
    for scalar in text.unicodeScalars where !isQuote(scalar) {
      defer {
        previous = scalar
      }
      if scalar == "\n", previous == "\r" {
        continue
      }
      shown.append(isLineBreak(scalar) ? " " : scalar)
    }

    guard String(shown).utf16.count > limit else {
      return String(shown)
    }

    var kept = String.UnicodeScalarView()
    var units = 0
    for scalar in shown {
      units += scalar.utf16.count
      guard units < limit else {
        break
      }
      kept.append(scalar)
    }
    return String(kept) + "…"
  }

  private static func isQuote(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar {
    case "\"", "'", "`", "\u{2018}", "\u{2019}", "\u{201A}", "\u{201B}", "\u{201C}", "\u{201D}",
         "\u{201E}", "\u{201F}", "\u{00AB}", "\u{00BB}", "\u{2039}", "\u{203A}", "\u{FF02}",
         "\u{FF07}":
      true
    default:
      false
    }
  }

  /// Every scalar that may end a line somewhere: a line feed, a carriage return, a vertical
  /// tab, a form feed, a next-line, and the line and paragraph separators.
  private static func isLineBreak(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar.value {
    case 0x0A ... 0x0D, 0x85, 0x2028, 0x2029:
      true
    default:
      false
    }
  }
}
