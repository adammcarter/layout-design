import MermaidRender
import SwiftUI

/// A window's pictures are drawn for the canvas they sit on.
extension MermaidAppearance {
  /// Light for a light window, dark for a dark one.
  init(_ scheme: ColorScheme) {
    self = scheme == .dark ? .dark : .light
  }
}
