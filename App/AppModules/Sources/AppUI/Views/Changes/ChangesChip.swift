import CanvasView
import SwiftUI

/// The floating changes chip: while changes from outside have landed on items out of view, a
/// system button in a glass capsule, as the zoom pill is built, at the top middle of the canvas
/// saying how many, which glides the view to show them. It comes and goes with the system's own
/// transition, at once with Reduce Motion on.
/// The chip is a system control.
struct ChangesChip: View {
  let zoom: CanvasZoom

  @Environment(\.accessibilityReduceMotion)
  private var reduceMotion

  var body: some View {
    let count = zoom.unseenChanges
    ZStack {
      if count > 0 {
        Button {
          zoom.showUnseenChanges()
        } label: {
          // The room round the words is part of the button, so the whole capsule takes a click.
          Text(Self.title(count: count))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .controlSize(.large)
        .accessibilityLabel(Self.spokenTitle(count: count))
        .glassEffect(.regular.interactive(), in: Capsule())
      }
    }
    .animation(reduceMotion ? nil : .default, value: count > 0)
  }

  /// What the chip shows: "1 Change", "3 Changes".
  static func title(count: Int) -> String {
    count == 1 ? "1 Change" : "\(count) Changes"
  }

  /// What the chip says it does, to someone who cannot see it: "Show 3 changes".
  static func spokenTitle(count: Int) -> String {
    count == 1 ? "Show 1 change" : "Show \(count) changes"
  }
}

#Preview("No changes: no chip") {
  ChangesChip(zoom: CanvasZoom())
    .padding(40)
}
