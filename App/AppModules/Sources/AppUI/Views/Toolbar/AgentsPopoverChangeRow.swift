import CoreDiagram
import SwiftUI

/// One line of Recent Changes in the Agents popover: the symbol for its kind, in a fixed-width
/// column, then its words on one line, the full words in the tooltip. A line that names an item
/// is a plain button the whole row wide that shows it; one that names nothing is dimmed.
struct AgentsPopoverChangeRow: View {
  let change: RecentChange
  let show: (ItemIdentifier) -> Void

  var body: some View {
    if let item = change.item {
      Button {
        show(item)
      } label: {
        label
      }
      .buttonStyle(.plain)
      .accessibilityHint("Shows it on the canvas")
    } else {
      label
    }
  }

  private var label: some View {
    HStack(spacing: 8) {
      Image(systemName: change.kind.symbolName)
        .foregroundStyle(.secondary)
        .frame(width: AgentsPopover.symbolWidth)
        .accessibilityHidden(true)
      Text(change.words)
        .foregroundStyle(change.item == nil ? .secondary : .primary)
        .lineLimit(1)
        .truncationMode(.tail)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .contentShape(.rect)
    .help(change.words)
  }
}
