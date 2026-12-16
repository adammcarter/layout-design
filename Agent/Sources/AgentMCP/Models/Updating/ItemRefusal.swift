/// Why a tool cannot work on the item an id names, or cannot make the note it was asked for.
enum ItemRefusal: Error, Equatable {
  /// No item has these ids; it carries them in the order given.
  case notInDiagram([String])

  /// The id names an item of another sort than the tool works on.
  case wrongSort(
    String,
    isA: ItemSort,
    wanted: ItemSort,
  )

  /// A note was given no words.
  case noteWithoutText

  /// A picture's focus named a note or an arrow; it carries the id and its sort.
  case notFocusable(
    String,
    isA: ItemSort,
  )

  /// An arrow's end or a note's pin named a figure, which nothing attaches to; it carries the
  /// id and its sort.
  case notAttachable(
    String,
    isA: ItemSort,
  )

  /// set_mermaid was asked to replace a figure written in another notation; it carries the id
  /// and the notation.
  case notMermaid(
    String,
    notation: String,
  )

  /// A new item would take the id of a figure; it carries the id.
  case takenByBlock(String)

  /// The sorts of item, in the agent's words.
  enum ItemSort: Equatable {
    case box
    case arrow
    case note
    case block
    case otherFigure

    fileprivate var withArticle: String {
      switch self {
      case .box:
        "a box"
      case .arrow:
        "an arrow"
      case .note:
        "a note"
      case .block:
        "a Mermaid block"
      case .otherFigure:
        "a picture in a notation this tool does not draw"
      }
    }

    /// What the item is, when the agent may not know, and how it is changed.
    fileprivate var fix: String {
      switch self {
      case .box:
        "Change it with update_node."
      case .arrow:
        "Change it with update_edge."
      case .note:
        "A note is not changed: remove it with remove_items, then pin another with add_note."
      case .block:
        """
        A Mermaid block is a picture drawn whole from Mermaid text, standing on its own \
        beside the boxes. Change it with set_mermaid, sending its id, or remove it with \
        remove_items.
        """
      case .otherFigure:
        "This tool does not change it; remove it with remove_items."
      }
    }
  }

  /// What is wrong and how to fix it.
  var sentence: String {
    switch self {
    case let .notInDiagram(identifiers):
      """
      \(identifiers.joined(separator: ", ")) \(identifiers.count == 1 ? "is" : "are") not in \
      the diagram. Read it with get_diagram to see its ids.
      """
    case let .wrongSort(identifier, isA, wanted):
      "\(identifier) is \(isA.withArticle), not \(wanted.withArticle). \(isA.fix)"
    case .noteWithoutText:
      "A note needs some words. Send its text."
    case let .notFocusable(identifier, isA):
      """
      \(identifier) is \(isA.withArticle), and focus takes boxes, groups and Mermaid blocks. \
      Name the boxes or groups round it instead, or leave focus out for the whole diagram.
      """
    case let .notAttachable(identifier, isA):
      """
      \(identifier) is \(isA.withArticle), and no arrow or note attaches to it. Join boxes \
      and pin notes to boxes or arrows. \(isA.fix)
      """
    case let .notMermaid(identifier, notation):
      """
      \(identifier) is written in \(notation), not Mermaid, and set_mermaid replaces only a \
      Mermaid block. Leave id out to add a new block, or remove that one with remove_items.
      """
    case let .takenByBlock(identifier):
      """
      \(identifier) is the id of a Mermaid block, and ids are unique. Give the new item another \
      id (or a name that makes another), or remove the block first with remove_items.
      """
    }
  }
}
