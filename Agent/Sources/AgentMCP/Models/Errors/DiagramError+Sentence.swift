import CoreDiagram

extension DiagramError {
  /// The rule the edit broke, the ids involved, and how to fix it.
  var sentence: String {
    switch self {
    case .invalidIdentifier, .invalidPresetName, .duplicateIdentifier, .itemNotFound,
         .wrongSortOfItem, .placeOutOfRange:
      namingSentence
    case .connectorEndNotFound, .connectorEndNotAShape, .containerNotFound,
         .containerNotAFrame, .containerLoop, .noteTargetNotFound, .noteTargetIsANote:
      referenceSentence
    case let .textOnlyShapeWithoutTitle(shape):
      "\(shape) is a text shape with no words. Give it a name, or choose another kind."
    case let .numberOutOfRange(item, field):
      "A number on \(item) (\(field)) is out of its range. Leave that value out."
    case .invalidFigureNotation, .noteTargetIsAFigure, .figureSourceBlank, .figureSourceTooLong,
         .figureTitleTooLong, .tooManyFigures:
      figureSentence
    }
  }

  private var figureSentence: String {
    switch self {
    case let .invalidFigureNotation(text):
      """
      "\(ShownText.excerpt(text))" is not a notation name. A Mermaid block's notation is \
      mermaid: add or replace one with set_mermaid.
      """
    case let .noteTargetIsAFigure(note, target):
      """
      The note \(note) is about \(target), but \(target) is a Mermaid block, and no arrow or \
      note attaches to it: a block is a picture drawn whole from Mermaid text, changed with \
      set_mermaid. Pin the note to a box or arrow, or leave about out for a free note.
      """
    case let .figureSourceBlank(figure):
      "The Mermaid block \(figure) has no text. Send its Mermaid text as source."
    case let .figureSourceTooLong(figure):
      """
      The Mermaid block \(figure) has more than \(Diagram.maximumFigureSourceLength) \
      characters of text. Say less, or split it into smaller blocks.
      """
    case let .figureTitleTooLong(figure):
      """
      The title of the Mermaid block \(figure) is longer than \
      \(Diagram.maximumFigureTitleLength) characters. Send a shorter title.
      """
    case let .tooManyFigures(count):
      """
      The diagram would hold \(count) Mermaid blocks, and a diagram holds at most \
      \(Diagram.maximumFigureCount). Remove a block with remove_items, or replace one with \
      set_mermaid and its id.
      """
    default:
      "The edit breaks a rule of diagrams."
    }
  }

  private var namingSentence: String {
    switch self {
    case let .invalidIdentifier(text):
      """
      "\(ShownText.excerpt(text))" is not an id. An id is 1 to 48 lowercase letters, digits \
      and hyphens, starting with a letter or digit. To name an item, send its id as \
      get_diagram lists it, not its name; for a new item, fix the id or leave it out to have \
      one made from the name.
      """
    case let .invalidPresetName(text):
      """
      "\(ShownText.excerpt(text))" is not a preset name. Use one of the kinds the tool \
      lists.
      """
    case let .duplicateIdentifier(identifier):
      """
      The id \(identifier) is already used, and ids are unique. Choose another, or leave id \
      out to have a free one made.
      """
    case let .itemNotFound(identifier):
      "\(identifier) is not in the diagram. Read it with get_diagram to see its ids."
    case let .wrongSortOfItem(identifier):
      """
      \(identifier) is not the sort of item that change works on. Read the diagram with \
      get_diagram to see what each id is.
      """
    case let .placeOutOfRange(item, place):
      "\(item) cannot go at place \(place) in its list. Choose a place inside the list."
    default:
      "The edit breaks a rule of diagrams."
    }
  }

  private var referenceSentence: String {
    switch self {
    case let .connectorEndNotFound(connector, end):
      """
      The arrow \(connector) ends at \(end), which is not in the diagram. Join boxes that are \
      there: read their ids with get_diagram, or add the box first.
      """
    case let .connectorEndNotAShape(connector, end):
      "The arrow \(connector) ends at \(end), which is not a box; arrows join boxes."
    case let .containerNotFound(shape, container):
      """
      The parent of \(shape), \(container), is not in the diagram. Name a group that is \
      there, or add the group earlier in the same call.
      """
    case let .containerNotAFrame(shape, container):
      """
      The parent of \(shape), \(container), is not a group, and only a group holds other \
      items. Name a group as the parent, or leave parent out.
      """
    case let .containerLoop(shape):
      "Following parents up from \(shape) comes back to it. Give it a parent outside itself."
    case let .noteTargetNotFound(note, target):
      """
      The note \(note) is about \(target), which is not in the diagram. Name a box or arrow \
      that is there, or leave about out for a free note.
      """
    case let .noteTargetIsANote(note, target):
      "The note \(note) is about \(target), which is a note; a note is about a box or arrow."
    default:
      "The edit breaks a rule of diagrams."
    }
  }
}
