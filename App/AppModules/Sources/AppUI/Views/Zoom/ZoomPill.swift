import CanvasView
import CoreGeometry
import SwiftUI

/// The floating zoom control: zoom out, the zoom now, and zoom in. A click on the zoom opens
/// the list of zooms to jump to. Everything in the pill is a
/// system control.
struct ZoomPill: View {
  let zoom: CanvasZoom

  /// The bounds of what the window's diagram has selected, for the list's Zoom to Selection;
  /// none when nothing is.
  var selection: Rect?

  var body: some View {
    GlassEffectContainer {
      HStack(spacing: 0) {
        button("Zoom Out", systemImage: "minus") {
          zoom.zoomOut()
        }
        .disabled(!zoom.canZoomOut)

        ZoomMenu(zoom: zoom, selection: selection)

        button("Zoom In", systemImage: "plus") {
          zoom.zoomIn()
        }
        .disabled(!zoom.canZoomIn)
      }
      .buttonStyle(.borderless)
      .controlSize(.large)
      .padding(.horizontal, 4)
      .padding(.vertical, 4)
      .glassEffect(.regular.interactive(), in: Capsule())
    }
  }

  /// A button showing only its symbol. The room round the symbol is part of the button, so
  /// it is as easy to hit as it looks: a bare minus sign is under 2 points tall.
  private func button(
    _ title: LocalizedStringKey,
    systemImage: String,
    action: @escaping () -> Void,
  ) -> some View {
    Button {
      ZoomMotion.rolling(action)
    } label: {
      Label(title, systemImage: systemImage)
        .labelStyle(.iconOnly)
        .frame(width: 26, height: 24)
        .contentShape(.rect)
    }
    .help(title)
  }
}

#Preview("No canvas yet") {
  ZoomPill(zoom: CanvasZoom())
    .padding(40)
}
