import MermaidRender
import SwiftUI

/// Where a window finds the renderer for its Mermaid figures: by default the app's one
/// renderer, made once for the whole process and shared by every window.
struct MermaidRenderingKey: EnvironmentKey {
  static let defaultValue: any MermaidRendering = LazyMermaidRenderer()
}
