import MermaidRender
import SwiftUI

/// The renderer a window draws its Mermaid figures with.
extension EnvironmentValues {
  var mermaidRendering: any MermaidRendering {
    get {
      self[MermaidRenderingKey.self]
    }
    set {
      self[MermaidRenderingKey.self] = newValue
    }
  }
}
