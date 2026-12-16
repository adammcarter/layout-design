import CoreGeometry

/// Measures text in the font its role is drawn with, and breaks it into lines that fit a width.
///
/// The drawing layer implements it with real fonts; tests use a fixed-width stand-in.
public protocol TextMeasuring {
  /// The size of the text on one line, drawn in its role's font.
  func size(
    of text: String,
    role: TextRole,
  ) -> Size

  /// The text broken into at most the given number of lines, each no wider than the width.
  func lines(
    of text: String,
    role: TextRole,
    width: Double,
    maximumCount: Int,
  ) -> [String]
}

public extension TextMeasuring {
  /// The text broken into lines by measuring one line at a time: words are kept whole but for
  /// a word wider than the width, which is split between characters where the width ends; a
  /// run of spaces counts as one. Text left over after the last line cuts that line short and
  /// ends it with an ellipsis, so the last line may hold fewer characters than fit. Text that fits
  /// is one line, as it is; text of nothing but spaces too wide to fit is one empty line.
  func lines(
    of text: String,
    role: TextRole,
    width: Double,
    maximumCount: Int,
  ) -> [String] {
    let fits: (String) -> Bool = { line in
      size(of: line, role: role).width <= width
    }
    guard !fits(text) || maximumCount < 1 else {
      return [text]
    }

    let lines = TextLines.broken(text, fits: fits)
    guard !lines.isEmpty else {
      return [""]
    }
    guard lines.count > maximumCount, maximumCount > 0 else {
      return lines
    }

    let last = lines[maximumCount - 1]
    return lines.prefix(maximumCount - 1) + [TextLines.ellipsized(last, fits: fits)]
  }
}

/// Line breaking built only on whether a line fits.
private enum TextLines {
  static let ellipsis = "\u{2026}"

  /// Every line the text breaks into, words whole but for one too wide for a line.
  static func broken(
    _ text: String,
    fits: (String) -> Bool,
  ) -> [String] {
    var lines: [String] = []
    var line = ""
    for word in text.split(whereSeparator: \.isWhitespace) {
      let longer = line.isEmpty ? String(word) : line + " " + word
      if fits(longer) {
        line = longer
        continue
      }

      if !line.isEmpty {
        lines.append(line)
      }
      let pieces = pieces(of: word, fits: fits)
      lines.append(contentsOf: pieces.dropLast())
      line = pieces.last ?? ""
    }
    return line.isEmpty ? lines : lines + [line]
  }

  /// The longest start of the text that fits with an ellipsis after it, its trailing spaces
  /// dropped, and the ellipsis.
  static func ellipsized(
    _ text: String,
    fits: (String) -> Bool,
  ) -> String {
    var kept = Substring(text)
    while !kept.isEmpty, !fits(kept.trimmingTrailingWhitespace + ellipsis) {
      kept = kept.dropLast()
    }
    return kept.trimmingTrailingWhitespace + ellipsis
  }

  /// The word in pieces that each fit: as many characters as fit in each, at least one.
  private static func pieces(
    of word: Substring,
    fits: (String) -> Bool,
  ) -> [String] {
    var pieces: [String] = []
    var piece = ""
    for character in word {
      let longer = piece + String(character)
      if piece.isEmpty || fits(longer) {
        piece = longer
      } else {
        pieces.append(piece)
        piece = String(character)
      }
    }
    return pieces + [piece]
  }
}

private extension Substring {
  var trimmingTrailingWhitespace: String {
    var trimmed = self
    while trimmed.last?.isWhitespace == true {
      trimmed = trimmed.dropLast()
    }
    return String(trimmed)
  }
}
