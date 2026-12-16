/// Turns free text into readable identifier text, byte by byte on its UTF-8 form.
enum IdentifierSlug {
  private static let lowercaseA = UInt8(ascii: "a")
  private static let lowercaseZ = UInt8(ascii: "z")
  private static let uppercaseA = UInt8(ascii: "A")
  private static let uppercaseZ = UInt8(ascii: "Z")
  private static let digitZero = UInt8(ascii: "0")
  private static let digitNine = UInt8(ascii: "9")

  /// The text with ASCII letters lowercased and kept, digits kept, every other run of bytes
  /// made one hyphen, and no hyphen at either end. Empty when nothing is kept.
  static func slug(_ text: String) -> String {
    var slug = ""
    var isAfterSeparator = false

    for byte in text.utf8 {
      guard let kept = keptByte(byte) else {
        isAfterSeparator = true
        continue
      }

      if isAfterSeparator, !slug.isEmpty {
        slug.append("-")
      }
      slug.append(Character(Unicode.Scalar(kept)))
      isAfterSeparator = false
    }

    return slug
  }

  /// The base alone for the first number, and the base cut to make room for `-number` for
  /// every later one, so the whole fits the longest identifier.
  static func candidate(
    base: String,
    number: Int,
  ) -> String {
    guard number > 1 else {
      return cut(base, toFit: TokenSyntax.maximumLength)
    }

    return numbered(base: base, number: number)
  }

  /// The base cut to make room for `-number`, then `-number`, so the whole fits the longest
  /// identifier.
  static func numbered(
    base: String,
    number: Int,
  ) -> String {
    let suffix = "-\(number)"
    return cut(base, toFit: TokenSyntax.maximumLength - suffix.utf8.count) + suffix
  }

  /// The ASCII text cut to at most `length` characters, with hyphens left at the cut
  /// trimmed.
  private static func cut(
    _ text: String,
    toFit length: Int,
  ) -> String {
    var cut = String(text.prefix(length))
    while cut.last == "-" {
      cut.removeLast()
    }

    return cut
  }

  private static func keptByte(_ byte: UInt8) -> UInt8? {
    if byte >= uppercaseA, byte <= uppercaseZ {
      return byte - uppercaseA + lowercaseA
    }

    let isKept = (byte >= lowercaseA && byte <= lowercaseZ)
      || (byte >= digitZero && byte <= digitNine)
    return isKept ? byte : nil
  }
}
