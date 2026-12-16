import CorePresets

/// One control of the selection bar, in the order the bar shows them: what the selection is
/// (Kind, Status), a divider, then what can be done to it. The one table a new control, such as
/// a font or a colour, joins.
enum SelectionBarItem: Hashable {
  /// The Kind menu: the kinds the one box can become, the current one ticked, if any.
  case kind(choices: [ShapePreset], current: ShapePreset?)

  /// The Status menu: the status every selected shape and arrow shares, ticked; none ticked when
  /// they differ (`isShared` false).
  case status(current: BadgePreset?, isShared: Bool)

  /// The line between what the selection is and what can be done to it.
  case divider

  /// A button.
  case action(SelectionBarAction)
}
