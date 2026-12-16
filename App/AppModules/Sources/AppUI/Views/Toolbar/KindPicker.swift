import CanvasRender
import SwiftUI

/// The grid inside the "Add a Box" popover: a headline over the
/// eight kinds in two rows of four, each a button with the kind's symbol over its name. The
/// symbol and name are the Insert menu's; the symbol is tinted as the canvas draws the kind's
/// icon, a group's in the secondary label colour.
struct KindPicker: View {
  /// Called with the kind chosen.
  let choose: (InsertItem) -> Void

  @Environment(\.colorScheme)
  private var colorScheme

  /// The grid's rows: the eight kinds, four to a row, in the skeleton's order.
  static let rows: [[InsertItem]] = [
    Array(InsertItem.boxes.prefix(4)),
    Array(InsertItem.boxes.dropFirst(4)),
  ]

  /// The colour of a kind's symbol in the colour scheme: the one the canvas draws its icon in,
  /// or the secondary label colour for a kind with no icon, the group.
  static func tint(
    for item: InsertItem,
    in scheme: ColorScheme,
  ) -> Color {
    let appearance: CanvasAppearance = scheme == .dark ? .dark : .light
    return item.iconColor(in: appearance).map { color in
      Color(cgColor: color)
    } ?? .secondary
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("Add a Box")
        .font(.headline)
        .padding(.leading, 4)
      Grid(horizontalSpacing: 4, verticalSpacing: 4) {
        ForEach(Self.rows, id: \.self) { row in
          GridRow {
            ForEach(row, id: \.self) { item in
              cell(for: item)
            }
          }
        }
      }
    }
    .padding(12)
  }

  /// One kind's button: its symbol over its name.
  private func cell(for item: InsertItem) -> some View {
    Button {
      choose(item)
    } label: {
      VStack(spacing: 6) {
        Group {
          if let symbol = item.symbolName {
            Image(systemName: symbol)
          }
        }
        .font(.title2)
        .foregroundStyle(Self.tint(for: item, in: colorScheme))
        .frame(height: 24)
        Text(item.title)
          .font(.callout)
      }
      .frame(width: 76, height: 58)
    }
    .buttonStyle(.accessoryBar)
    .accessibilityLabel(item.title)
  }
}
