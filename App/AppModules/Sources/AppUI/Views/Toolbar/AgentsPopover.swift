import CoreDiagram
import SwiftUI

/// What the toolbar's Agents button opens: a row for each connected agent, its name over what it
/// is doing here ("No agents connected", dimmed, when none), the system's Follow changes switch,
/// bound to the window's zoom, and, once a change from outside has come, Recent Changes below one
/// divider: its lines, newest first, each with a symbol for its
/// kind. A line that shows an item is a plain button that shows it on the canvas, leaving the
/// popover open; one that shows nothing is dimmed. The popover fits its content and never
/// scrolls: it shows the newest `mostLines` lines and counts the rest in one dimmed line. Its
/// content is one unchanging tree, since swapping it into a scroll view as lines arrived made the
/// system's read of the file fail during a reload. With neither agents nor lines, the system's
/// empty state.
struct AgentsPopover: View {
  /// The popover's width, in points.
  static let width: CGFloat = 300

  /// The most lines of Recent Changes shown; the rest are counted in one line.
  static let mostLines = 10

  /// The width of the symbol column, so the words of every row line up.
  static let symbolWidth: CGFloat = 18

  private let rows: [AgentsSummaryRow]
  private let label: String
  private let changes: [RecentChange]
  private let show: (ItemIdentifier) -> Void

  /// Whether the window's canvas follows changes from outside, as the switch shows and sets.
  @Binding
  private var follows: Bool

  /// The popover for the agents summary and the window's recent changes, its switch bound to
  /// `follows`; a click on a line that names an item calls `show` with it.
  init(
    summary: AgentsSummary,
    changes: [RecentChange],
    follows: Binding<Bool>,
    show: @escaping (ItemIdentifier) -> Void,
  ) {
    rows = summary.rows
    label = summary.label
    self.changes = changes
    _follows = follows
    self.show = show
  }

  /// The popover for agent rows, the words for no agents, and the window's recent changes, its
  /// switch bound to `follows`.
  init(
    rows: [AgentsSummaryRow],
    label: String,
    changes: [RecentChange],
    follows: Binding<Bool>,
    show: @escaping (ItemIdentifier) -> Void,
  ) {
    self.rows = rows
    self.label = label
    self.changes = changes
    _follows = follows
    self.show = show
  }

  /// The lines shown: the newest `mostLines`.
  static func shown(_ changes: [RecentChange]) -> [RecentChange] {
    Array(changes.prefix(mostLines))
  }

  /// The words counting the lines not shown, such as "12 earlier changes"; none when all show.
  static func earlierWords(among changes: [RecentChange]) -> String? {
    let earlier = changes.count - mostLines
    guard earlier > 0 else {
      return nil
    }

    return earlier == 1 ? "1 earlier change" : "\(earlier) earlier changes"
  }

  var body: some View {
    if rows.isEmpty, changes.isEmpty {
      ContentUnavailableView(label, systemImage: AgentsButton.symbolName)
        .frame(width: Self.width)
    } else {
      content
        .frame(width: Self.width)
    }
  }

  private var content: some View {
    VStack(alignment: .leading, spacing: 10) {
      agents
      followSwitch
      if !changes.isEmpty {
        Divider()
        recentChanges
      }
    }
    .padding(14)
    .frame(maxWidth: .infinity, alignment: .leading)
    .fixedSize(horizontal: false, vertical: true)
  }

  private var agents: some View {
    VStack(alignment: .leading, spacing: 8) {
      if rows.isEmpty {
        AgentsPopoverAgentRow(name: label, status: nil)
      } else {
        ForEach(rows, id: \.name) { row in
          AgentsPopoverAgentRow(name: row.name, status: row.status)
        }
      }
    }
  }

  /// The system's switch, its words on the left and the switch at the trailing edge.
  private var followSwitch: some View {
    Toggle(isOn: $follows) {
      Text("Follow changes")
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    .toggleStyle(.switch)
    .controlSize(.small)
    .accessibilityLabel("Follow changes")
    .help("Moves the view to what changes")
  }

  private var recentChanges: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text("Recent Changes")
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.secondary)
        .accessibilityAddTraits(.isHeader)
        .padding(.bottom, 2)
      ForEach(Self.shown(changes)) { change in
        AgentsPopoverChangeRow(change: change, show: show)
      }
      if let earlier = Self.earlierWords(among: changes) {
        HStack(spacing: 8) {
          Image(systemName: "ellipsis")
            .frame(width: Self.symbolWidth)
            .accessibilityHidden(true)
          Text(earlier)
        }
        .foregroundStyle(.secondary)
      }
    }
  }
}

// MARK: - Previews

private enum AgentsPopoverSamples {
  static func change(
    _ id: Int,
    _ kind: ChangeKind,
    _ words: String,
    _ item: String?,
  ) -> RecentChange {
    RecentChange(
      id: id,
      kind: kind,
      words: words,
      item: item.flatMap { name in
        try? ItemIdentifier(validating: name)
      },
    )
  }

  static let five = [
    change(1, .added, "Added Refunds", "refunds"),
    change(2, .connected, "Connected Gateway to Refunds", "gateway--refunds"),
    change(3, .changed, "Renamed Web Shop to Storefront", "web"),
    change(4, .removed, "Removed Checkout", nil),
    change(5, .added, "Added Payment Reconciliation Service for Ov\u{2026}", "long"),
  ]

  static let twelve = (1 ... 12).map { index in
    change(index, .changed, "Changed Box \(index)", "box\(index)")
  }
}

#Preview("One agent working, five lines") {
  AgentsPopover(
    rows: [AgentsSummaryRow(name: "Claude Code", status: "Changing Storefront")],
    label: "Claude Code is connected",
    changes: AgentsPopoverSamples.five,
    follows: .constant(false),
    show: { _ in },
  )
}

#Preview("No agents, two lines") {
  AgentsPopover(
    rows: [],
    label: "No agents connected",
    changes: [
      AgentsPopoverSamples.change(1, .summary, "Changed 19 items", nil),
      AgentsPopoverSamples.change(2, .connected, "Connected Gateway to Refunds", "a--b"),
    ],
    follows: .constant(false),
    show: { _ in },
  )
}

#Preview("Two agents, twelve lines: ten shown") {
  AgentsPopover(
    rows: [
      AgentsSummaryRow(name: "Claude Code", status: "Adding Refunds and 3 more"),
      AgentsSummaryRow(name: "Claude Code 2", status: "Idle"),
    ],
    label: "2 agents connected",
    changes: AgentsPopoverSamples.twelve,
    follows: .constant(false),
    show: { _ in },
  )
}

#Preview("Follow changes off, five lines") {
  @Previewable @State
  var follows = false
  AgentsPopover(
    rows: [AgentsSummaryRow(name: "Claude Code", status: "Adding Refunds and 3 more")],
    label: "Claude Code is connected",
    changes: AgentsPopoverSamples.five,
    follows: $follows,
    show: { _ in },
  )
}

#Preview("Follow changes on, no lines") {
  @Previewable @State
  var follows = true
  AgentsPopover(
    rows: [AgentsSummaryRow(name: "Claude Code", status: "Idle")],
    label: "Claude Code is connected",
    changes: [],
    follows: $follows,
    show: { _ in },
  )
}

#Preview("Empty") {
  AgentsPopover(
    rows: [],
    label: "No agents connected",
    changes: [],
    follows: .constant(false),
    show: { _ in },
  )
}
