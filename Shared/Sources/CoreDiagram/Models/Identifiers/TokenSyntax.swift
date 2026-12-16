/// The rule every checked token in a diagram follows, shared by item identifiers and
/// preset names: 1 to 48 lowercase ASCII letters, digits and hyphens, starting with a
/// letter or digit, checked byte by byte on the UTF-8 form.
enum TokenSyntax {
  static let maximumLength = 48

  private static let lowercaseA = UInt8(ascii: "a")
  private static let lowercaseZ = UInt8(ascii: "z")
  private static let digitZero = UInt8(ascii: "0")
  private static let digitNine = UInt8(ascii: "9")
  private static let hyphen = UInt8(ascii: "-")

  static func isWellFormed(_ text: String) -> Bool {
    let bytes = text.utf8
    guard let first = bytes.first, bytes.count <= maximumLength else {
      return false
    }

    return isLetterOrDigit(first) && bytes.allSatisfy(isAllowed)
  }

  private static func isAllowed(_ byte: UInt8) -> Bool {
    isLetterOrDigit(byte) || byte == hyphen
  }

  private static func isLetterOrDigit(_ byte: UInt8) -> Bool {
    let isLowercaseLetter = byte >= lowercaseA && byte <= lowercaseZ
    let isDigit = byte >= digitZero && byte <= digitNine

    return isLowercaseLetter || isDigit
  }
}
