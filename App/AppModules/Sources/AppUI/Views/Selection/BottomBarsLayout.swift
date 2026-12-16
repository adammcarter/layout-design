import SwiftUI

/// Lays the window's bottom controls out over the canvas: the zoom pill, its first view, 20
/// points in from the bottom-left corner, and the selection bar, its second view if any, where
/// `SelectionBarPosition` puts it beside the pill. It takes all the room it is offered.
struct BottomBarsLayout: Layout {
  /// How far the zoom pill stands in from the window's left and bottom edges.
  static let pillInset: CGFloat = 20

  func sizeThatFits(
    proposal: ProposedViewSize,
    subviews _: Subviews,
    cache _: inout Void,
  ) -> CGSize {
    proposal.replacingUnspecifiedDimensions()
  }

  func placeSubviews(
    in bounds: CGRect,
    proposal _: ProposedViewSize,
    subviews: Subviews,
    cache _: inout Void,
  ) {
    guard let pill = subviews.first else {
      return
    }

    let pillSize = pill.sizeThatFits(.unspecified)
    let pillFrame = CGRect(
      x: Self.pillInset,
      y: bounds.height - Self.pillInset - pillSize.height,
      width: pillSize.width,
      height: pillSize.height,
    )
    pill.place(
      at: CGPoint(x: bounds.minX + pillFrame.minX, y: bounds.minY + pillFrame.minY),
      proposal: ProposedViewSize(pillSize),
    )
    for bar in subviews.dropFirst() {
      let size = bar.sizeThatFits(.unspecified)
      let frame = SelectionBarPosition.frame(in: bounds.size, pill: pillFrame, bar: size)
      bar.place(
        at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
        proposal: ProposedViewSize(size),
      )
    }
  }
}
