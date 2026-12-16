import CoreDiagram
import SwiftUI

/// The toolbar's agents button: the system's own button with the `sparkles` symbol, plain with
/// no agent connected and filled in the accent colour with one or more, saying who is connected
/// in its tooltip and to accessibility. It opens the system's popover (`AgentsPopover`) listing
/// each connected agent's name and the window's Recent Changes.
struct AgentsButton: View {
  /// The button's symbol.
  static var symbolName: String {
    ToolbarAction.agents.symbolName ?? "sparkles"
  }

  let summary: AgentsSummary

  /// The window's Recent Changes, newest first.
  var changes: [RecentChange] = []

  /// Whether the window's canvas follows changes from outside, as the popover's switch sets.
  var follows: Binding<Bool> = .constant(false)

  /// Shows an item a line of Recent Changes names on the canvas.
  var show: (ItemIdentifier) -> Void = { _ in }

  @State
  private var isShowing = false

  var body: some View {
    Button {
      isShowing.toggle()
    } label: {
      label
    }
    .help(summary.label)
    .accessibilityLabel(summary.label)
    .popover(isPresented: $isShowing, arrowEdge: .bottom) {
      AgentsPopover(summary: summary, changes: changes, follows: follows, show: show)
    }
  }

  @ViewBuilder
  private var label: some View {
    let label = Label(ToolbarAction.agents.title, systemImage: Self.symbolName)
    if summary.isConnected {
      label
        .foregroundStyle(.tint)
    } else {
      label
    }
  }
}
