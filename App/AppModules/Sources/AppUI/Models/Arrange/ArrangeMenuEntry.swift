/// One place in the Arrange menu: an item, a divider, or a submenu of its own entries.
indirect enum ArrangeMenuEntry: Hashable, Sendable {
  /// An item of the menu.
  case item(ArrangeItem)

  /// A line between two groups of items.
  case divider

  /// A submenu, with its title and its entries.
  case submenu(String, [Self])

  /// The Arrange menu, top to bottom: Bring to Front and Send to Back; the Align and Distribute
  /// submenus; then Tidy Up, Group and Ungroup.
  static let all: [Self] = [
    .item(.bringToFront),
    .item(.sendToBack),
    .divider,
    .submenu("Align", [
      .item(.align(.left)),
      .item(.align(.centre)),
      .item(.align(.right)),
      .divider,
      .item(.align(.top)),
      .item(.align(.middle)),
      .item(.align(.bottom)),
    ]),
    .submenu("Distribute", ArrangeItem.distributes.map(Self.item)),
    .divider,
    .item(.tidyUp),
    .item(.group),
    .item(.ungroup),
  ]
}
