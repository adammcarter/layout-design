import SwiftUI

/// One agent in the Agents popover: `sparkles` in the tint colour, the name, and under it what
/// the agent is doing. With no status it is the dimmed
/// "No agents connected" row.
struct AgentsPopoverAgentRow: View {
  let name: String
  let status: String?

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: 8) {
      Image(systemName: AgentsButton.symbolName)
        .foregroundStyle(status == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tint))
        .frame(width: AgentsPopover.symbolWidth)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 1) {
        Text(name)
          .font(status == nil ? .body : .body.weight(.medium))
          .foregroundStyle(status == nil ? .secondary : .primary)
          .lineLimit(1)
        if let status {
          Text(status)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.tail)
        }
      }
    }
    .accessibilityElement(children: .combine)
  }
}
