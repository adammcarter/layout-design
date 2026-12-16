/// Which way Bring to Front and Send to Back move the selection in the diagram's order.
public enum OrderMove: Hashable, Sendable, CaseIterable {
  /// To the front: after every other item of its sort, drawn over them.
  case front

  /// To the back: before every other item of its sort, drawn under them.
  case back
}
