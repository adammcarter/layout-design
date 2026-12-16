import Foundation

/// A PNG and its size in pixels.
public struct DrawnPicture: Equatable, Sendable {
  /// The PNG's bytes.
  public let png: Data

  /// Its width in pixels.
  public let width: Int

  /// Its height in pixels.
  public let height: Int

  /// A PNG of so many pixels.
  public init(
    png: Data,
    width: Int,
    height: Int,
  ) {
    self.png = png
    self.width = width
    self.height = height
  }
}
