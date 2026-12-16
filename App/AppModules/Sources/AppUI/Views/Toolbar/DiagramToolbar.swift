import CanvasView
import Foundation
import SwiftUI

/// A document window's toolbar, in the Mac's own bar beside the document's title: Box, Shape,
/// Text, Note and Connect in the middle, Undo, Redo and Agents at the trailing end. Every button
/// is the
/// system's own, reads its title, symbol, tooltip and enabled state from `ToolbarAction`, and
/// follows the window's diagram as it changes. Box opens the "Add a Box" popover, anchored to
/// it; Shape is a menu of the four plain shapes; Agents shows the agents connected to the
/// window's file, followed as they come and go, and the window's Recent Changes.
struct DiagramToolbar: ToolbarContent {
  let live: LiveDiagram
  let zoom: CanvasZoom

  @Bindable
  var addBox: AddBoxPopover

  /// The app's connected agents; none shows none.
  var agents: ConnectedAgents?

  /// The window's file; none, for a document never saved, has no agents.
  var fileURL: URL?

  var body: some ToolbarContent {
    ToolbarItemGroup(placement: .principal) {
      ForEach(ToolbarAction.adding, id: \.self) { action in
        control(for: action)
      }
    }
    ToolbarItemGroup(placement: .primaryAction) {
      ForEach(ToolbarAction.history + ToolbarAction.presence, id: \.self) { action in
        control(for: action)
      }
    }
  }

  /// The action's control: Box's button with its popover, Shape's menu, or a plain button.
  @ViewBuilder
  private func control(for action: ToolbarAction) -> some View {
    switch action {
    case .box:
      button(for: action)
        .popover(isPresented: $addBox.isShowing, arrowEdge: .bottom) {
          KindPicker { item in
            addBox.choose(item, in: live, zoom: zoom)
          }
        }
    case .shape:
      Menu {
        ForEach(action.menuItems, id: \.self) { item in
          Button(item.title) {
            item.perform(in: live, zoom: zoom)
          }
          .disabled(!item.isEnabled(in: live))
        }
      } label: {
        label(for: action)
      }
      .help(action.help(in: live))
      .disabled(!action.isEnabled(in: live))
    case .agents:
      AgentsButton(
        summary: agents?.summary(
          forFile: fileURL,
          titles: live.diagram.title(ofItemNamed:),
        ) ?? AgentsSummary(agents: []),
        changes: live.recentChanges.lines,
        follows: Bindable(zoom).followsChanges,
      ) { item in
        zoom.show(RecentChanges.items(showing: item, in: live.diagram))
      }
    case .text, .note, .connect, .undo, .redo:
      button(for: action)
    }
  }

  /// A button that carries the action out.
  private func button(for action: ToolbarAction) -> some View {
    Button {
      action.perform(in: live, zoom: zoom, addBox: addBox)
    } label: {
      label(for: action)
    }
    .help(action.help(in: live))
    .disabled(!action.isEnabled(in: live))
  }

  /// The action's title with its symbol, so the system shows the symbol and keeps the name for
  /// accessibility and the overflow menu.
  @ViewBuilder
  private func label(for action: ToolbarAction) -> some View {
    if let symbol = action.symbolName {
      Label(action.title, systemImage: symbol)
    } else {
      Text(action.title)
    }
  }
}
