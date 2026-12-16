import CanvasView
import CorePresets
import SwiftUI

/// The selection bar, the person's place to edit what is selected: a glass capsule of the system's
/// own controls, built as the zoom pill is, holding the controls `SelectionBarControls` lists:
/// Kind and Status are menus with the current choice ticked, then a divider, then buttons. Every
/// control has a tooltip; every button a target 28 by 26 points. While the window is busy every
/// control is dimmed.
struct SelectionBar: View {
  let controls: SelectionBarControls
  let isEnabled: Bool
  let live: LiveDiagram
  let zoom: CanvasZoom?

  var body: some View {
    GlassEffectContainer {
      HStack(spacing: 6) {
        ForEach(controls.items, id: \.self) { item in
          control(for: item)
        }
      }
      .font(.system(size: 14))
      .buttonStyle(.borderless)
      .menuStyle(.borderlessButton)
      .controlSize(.large)
      .disabled(!isEnabled)
      .padding(.horizontal, 12)
      .padding(.vertical, 5)
      .glassEffect(.regular.interactive(), in: Capsule())
    }
  }

  /// The item's control.
  @ViewBuilder
  private func control(for item: SelectionBarItem) -> some View {
    switch item {
    case let .kind(choices, current):
      kindMenu(choices, current: current)
    case let .status(current, isShared):
      statusMenu(current: isShared ? current : nil, isShared: isShared)
    case .divider:
      Divider()
        .frame(height: 20)
        .padding(.horizontal, 2)
    case let .action(action):
      button(for: action)
    }
  }

  /// The Kind menu: the kinds the box can become, each with its symbol, the current one ticked.
  private func kindMenu(
    _ choices: [ShapePreset],
    current: ShapePreset?,
  ) -> some View {
    Menu {
      ForEach(choices, id: \.self) { kind in
        Toggle(isOn: chosen(current == kind, .kind(kind))) {
          Label(
            SelectionBarControls.title(of: kind),
            systemImage: SelectionBarControls.symbol(of: kind),
          )
        }
      }
    } label: {
      target(SelectionBarControls.kindSymbol(for: current))
    }
    .fixedSize()
    .help(SelectionBarAction.kind(.service).help)
  }

  /// The Status menu: None, New, Changed and Removed, the status the selection shares ticked.
  private func statusMenu(
    current: BadgePreset?,
    isShared: Bool,
  ) -> some View {
    Menu {
      ForEach(SelectionBarControls.statuses, id: \.self) { status in
        Toggle(SelectionBarControls.title(of: status), isOn: chosen(
          isShared && current == status,
          .status(status),
        ))
      }
    } label: {
      target(SelectionBarAction.statusSymbol)
    }
    .fixedSize()
    .help(SelectionBarAction.status(nil).help)
  }

  /// A button that carries the action out.
  private func button(for action: SelectionBarAction) -> some View {
    Button(role: action == .delete ? .destructive : nil) {
      action.perform(in: live, zoom: zoom)
    } label: {
      target(action.symbolName ?? "")
    }
    .help(action.help)
  }

  /// A menu item's tick: on when it is the current choice; choosing it carries the action out.
  private func chosen(
    _ isCurrent: Bool,
    _ action: SelectionBarAction,
  ) -> Binding<Bool> {
    Binding {
      isCurrent
    } set: { _ in
      action.perform(in: live, zoom: zoom)
    }
  }

  /// The symbol with room round it, so the control is as easy to hit as it looks.
  private func target(_ symbol: String) -> some View {
    Image(systemName: symbol)
      .frame(width: 28, height: 26)
      .contentShape(.rect)
  }
}
