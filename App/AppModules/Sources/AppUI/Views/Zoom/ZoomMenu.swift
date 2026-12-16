import CanvasView
import CoreGeometry
import SwiftUI

/// The percentage in the zoom pill. It shows the zoom, and a click opens the system's menu of
/// zooms to jump to, with a tick by the one the canvas is on, then Zoom to Selection, dimmed
/// with nothing selected, and Zoom to Fit (`ZoomListEntry`).
struct ZoomMenu: View {
  private static let percent = FloatingPointFormatStyle<Double>.Percent()
    .precision(.fractionLength(0))

  let zoom: CanvasZoom

  /// The bounds of what the window's diagram has selected, in the scene's units; none when
  /// nothing is.
  var selection: Rect?

  @Environment(\.accessibilityReduceMotion)
  private var reduceMotion

  var body: some View {
    Menu {
      ForEach(ZoomListEntry.all, id: \.self) { entry in
        switch entry {
        case let .stop(stop):
          Toggle(isOn: isOn(stop)) {
            Text(stop, format: Self.percent)
          }
        case .divider:
          Divider()
        case let .command(command):
          Button(command.title) {
            command.perform(on: zoom, selection: selection)
          }
          .disabled(!command.isEnabled(zoom: zoom, selection: selection))
        }
      }
    } label: {
      Text(zoom.scale, format: Self.percent)
        .font(.callout.weight(.medium))
        .monospacedDigit()
        .contentTransition(.numericText(value: zoom.scale))
        .transaction { transaction in
          if reduceMotion {
            transaction.animation = nil
          }
        }
        .frame(width: 44, height: 24)
        .contentShape(.rect)
    }
    .menuStyle(.button)
    .buttonStyle(.plain)
    .menuIndicator(.hidden)
    .help("Zoom")
    .accessibilityLabel("Zoom")
    .accessibilityValue(Text(zoom.scale, format: Self.percent))
  }

  /// Whether the canvas is on the given stop. Turning it on zooms there.
  private func isOn(_ stop: Double) -> Binding<Bool> {
    Binding {
      zoom.stop == stop
    } set: { _ in
      ZoomMotion.rolling {
        zoom.zoom(to: stop)
      }
    }
  }
}

#Preview("No canvas yet") {
  ZoomMenu(zoom: CanvasZoom())
    .padding(40)
}
