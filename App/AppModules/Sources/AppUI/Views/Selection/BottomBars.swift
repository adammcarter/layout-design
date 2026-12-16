import CanvasView
import CoreGeometry
import SwiftUI

/// The window's controls along the bottom of the canvas: the zoom pill at the left and, while the
/// window's diagram offers it, the selection bar in the middle (`BottomBarsLayout`). The bar
/// comes and goes with `SelectionBarMotion`, at once with Reduce Motion on.
struct BottomBars: View {
  let zoom: CanvasZoom

  /// The bounds of what is selected, for the zoom list's Zoom to Selection.
  let selection: Rect?

  /// The window's diagram, for the selection bar; none shows no bar.
  let live: LiveDiagram?

  /// Told how high a strip along the window's bottom the bars cover, as it changes.
  var onCoveredBottom: (CGFloat) -> Void = { _ in
    // Nobody to tell.
  }

  @State
  private var pillHeight: CGFloat = 0

  @State
  private var barHeight: CGFloat = 0

  @Environment(\.accessibilityReduceMotion)
  private var reduceMotion

  var body: some View {
    let controls = live?.barControls
    BottomBarsLayout {
      ZoomPill(zoom: zoom, selection: selection)
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { height in
          pillHeight = height
        }
      if let live, let controls {
        SelectionBar(controls: controls, isEnabled: live.isBarEnabled, live: live, zoom: zoom)
          .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
          } action: { height in
            barHeight = height
          }
          .transition(SelectionBarMotion.transition)
      }
    }
    .animation(SelectionBarMotion.animation(reduceMotion: reduceMotion), value: controls != nil)
    .onChange(of: covered(hasBar: controls != nil), initial: true) { _, height in
      onCoveredBottom(height)
    }
  }

  /// How high a strip along the bottom the bars cover: the pill's inset and the taller bar,
  /// both sitting on the same bottom line.
  private func covered(hasBar: Bool) -> CGFloat {
    BottomBarsLayout.pillInset + max(pillHeight, hasBar ? barHeight : 0)
  }
}
