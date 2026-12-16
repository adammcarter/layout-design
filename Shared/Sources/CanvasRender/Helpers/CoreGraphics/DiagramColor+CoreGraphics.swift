import CoreDiagram
import CoreGraphics

package extension DiagramColor {
  /// The stored colour, exactly as stored, as an sRGB Core Graphics colour.
  var cgColor: CGColor {
    CGColor(
      srgbRed: red,
      green: green,
      blue: blue,
      alpha: opacity,
    )
  }
}
