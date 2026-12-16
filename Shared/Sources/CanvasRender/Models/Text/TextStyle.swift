import AppKit
import CoreBehaviour
import CoreText

/// The one table of fonts, shared by the measurer and the painter so both agree on sizes.
enum TextStyle {
  static func font(for role: TextRole) -> CTFont {
    switch role {
    case .title:
      NSFont.systemFont(ofSize: 13, weight: .semibold) as CTFont
    case .subtitle:
      NSFont.systemFont(ofSize: 11, weight: .regular) as CTFont
    case .frameTitle:
      NSFont.systemFont(ofSize: 11, weight: .medium) as CTFont
    case .badge:
      NSFont.systemFont(ofSize: 9, weight: .bold) as CTFont
    case .connectorLabel:
      NSFont.systemFont(ofSize: 11, weight: .regular) as CTFont
    case .connectorSubtitle:
      NSFont.systemFont(ofSize: 10, weight: .regular) as CTFont
    case .note:
      NSFont.systemFont(ofSize: 12, weight: .regular) as CTFont
    }
  }

  /// The height of one line in the role's font.
  static func lineHeight(of role: TextRole) -> Double {
    let font = font(for: role)
    return CTFontGetAscent(font) + CTFontGetDescent(font) + CTFontGetLeading(font)
  }

  /// One line of text in the role's font and the given colour.
  static func line(
    _ text: String,
    role: TextRole,
    color: CGColor,
  ) -> CTLine {
    let attributes: [NSAttributedString.Key: Any] = [
      NSAttributedString.Key(kCTFontAttributeName as String): font(for: role),
      NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
    ]
    return CTLineCreateWithAttributedString(
      NSAttributedString(string: text, attributes: attributes),
    )
  }

  /// The text broken into lines no wider than the width where the system would break them, at most
  /// the count of them; the last line holds all the text left, for the painter to cut. No lines
  /// when the count is not positive or the text is empty.
  static func wrappedLines(
    of text: String,
    role: TextRole,
    width: Double,
    maximumCount: Int,
  ) -> [String] {
    let whole = text as NSString
    let typesetter = CTTypesetterCreateWithAttributedString(
      NSAttributedString(
        string: text,
        attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font(for: role)],
      ),
    )
    var lines: [String] = []
    var start = 0
    while start < whole.length, lines.count < maximumCount {
      let isLast = lines.count == maximumCount - 1
      let count = isLast
        ? whole.length - start
        : max(CTTypesetterSuggestLineBreak(typesetter, start, width), 1)
      let line = whole.substring(with: NSRange(location: start, length: count))
      lines.append(
        line.split(whereSeparator: \.isNewline).joined(separator: " ")
          .trimmingCharacters(in: .whitespaces),
      )
      start += count
    }
    return lines
  }

  /// How wide a line is drawn.
  static func width(of line: CTLine) -> Double {
    CTLineGetTypographicBounds(line, nil, nil, nil)
  }
}
