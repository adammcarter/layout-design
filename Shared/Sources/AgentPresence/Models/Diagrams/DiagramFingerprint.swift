import CryptoKit
import Foundation

/// Names a diagram's file without carrying its path: the hex SHA-256 of the file's path, once
/// its symbolic links are resolved and its `.` and `..` are standardised. The tool and the app
/// each make it from the file they hold, so the same file gives the same fingerprint.
public struct DiagramFingerprint: Hashable, Sendable, Codable {
  /// The number of hex digits a fingerprint has.
  static let length = 64

  /// The fingerprint as 64 lowercase hex digits.
  public let hexDigest: String

  /// The fingerprint of the file.
  ///
  /// - Parameter fileURL: The diagram's file. Its folder's links are resolved even before the
  ///   file exists, so a file has one fingerprint before and after it is made.
  public init(fileURL: URL) {
    let file = fileURL.standardizedFileURL
    let path = file.deletingLastPathComponent().resolvingSymlinksInPath()
      .appending(path: file.lastPathComponent)
      .resolvingSymlinksInPath()
      .path
    hexDigest = SHA256.hash(data: Data(path.utf8))
      .map { byte in
        String(format: "%02x", byte)
      }
      .joined()
  }

  /// A fingerprint read back from its digits, or nil unless they are 64 lowercase hex digits.
  init?(hexDigest: String) {
    let digits = hexDigest.utf8
    guard digits.count == Self.length,
          digits.allSatisfy({ digit in
            (UInt8(ascii: "0") ... UInt8(ascii: "9")).contains(digit)
              || (UInt8(ascii: "a") ... UInt8(ascii: "f")).contains(digit)
          })
    else {
      return nil
    }

    self.hexDigest = hexDigest
  }

  /// Reads a fingerprint from its digits, refusing anything else.
  ///
  /// - Parameter decoder: The decoder holding one string.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.singleValueContainer()
    guard let fingerprint = try Self(hexDigest: container.decode(String.self)) else {
      throw DecodingError.dataCorruptedError(
        in: container,
        debugDescription: "A fingerprint is 64 lowercase hex digits.",
      )
    }

    self = fingerprint
  }

  /// Writes the fingerprint as its digits.
  ///
  /// - Parameter encoder: The encoder to write one string to.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.singleValueContainer()
    try container.encode(hexDigest)
  }
}
