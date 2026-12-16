import CoreDiagram
import CoreGeometry
import CoreLayout

extension SceneNote {
  /// Everything a note draws that takes up room: its card and the ends of its pin.
  var drawnFrames: [Rect] {
    let ends = [pin?.start, pin?.end].compactMap(\.self).map { point in
      Rect(origin: point, size: .zero)
    }

    return [frame] + ends
  }

  /// Lays the note out as a card of the given lines with its top-left corner at the origin,
  /// and its pin to the item when it has one. Notes stacked on one item get a lane each, so
  /// their pins run side by side.
  init(
    laying note: DiagramNote,
    lines: [String],
    at origin: Point,
    pinnedTo item: ShapeOutline?,
    lane: RouteLane = .only,
    measurer: some TextMeasuring,
  ) {
    let lineHeight = Self.lineHeight(measurer: measurer)
    let frame = Rect(
      origin: origin,
      size: Self.cardSize(lineCount: lines.count, measurer: measurer),
    )
    let texts = lines.enumerated().filter { !$0.element.isEmpty }.map { index, line in
      SceneText(
        text: line,
        role: .note,
        frame: Rect(
          x: frame.minX + NoteMetrics.padding.horizontal,
          y: frame.minY + NoteMetrics.padding.vertical
            + Double(index) * (lineHeight + NoteMetrics.lineGap),
          width: NoteMetrics.textWidth,
          height: lineHeight,
        ),
        isCentered: false,
        isStruckThrough: false,
      )
    }

    self.init(
      id: note.id,
      frame: frame,
      texts: texts,
      pin: item.flatMap { item in
        Self.pin(from: frame, to: item, lane: lane)
      },
    )
  }

  /// A card's size: a fixed width, and as tall as its lines with the gaps between them.
  static func cardSize(
    lineCount: Int,
    measurer: some TextMeasuring,
  ) -> Size {
    let count = Double(max(lineCount, 1))
    let lines = count * lineHeight(measurer: measurer) + (count - 1) * NoteMetrics.lineGap

    return Size(
      width: NoteMetrics.width,
      height: lines + NoteMetrics.padding.vertical * 2,
    )
  }

  /// The text broken into lines that fit the card. Words are kept whole, but for a word
  /// wider than the card, which is split where the card ends; a new line in the text starts
  /// a new line; a run of spaces counts as one; blank lines at the end are dropped.
  static func lines(
    of text: String,
    measurer: some TextMeasuring,
  ) -> [String] {
    var lines: [String] = []
    for paragraph in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
      var line = ""
      for word in paragraph.split(whereSeparator: \.isWhitespace) {
        let longer = line.isEmpty ? String(word) : line + " " + word
        if fits(longer, measurer: measurer) {
          line = longer
          continue
        }

        if !line.isEmpty {
          lines.append(line)
        }
        let pieces = pieces(of: word, measurer: measurer)
        lines.append(contentsOf: pieces.dropLast())
        line = pieces.last ?? ""
      }
      lines.append(line)
    }

    while lines.count > 1, lines.last?.isEmpty == true {
      lines.removeLast()
    }
    return lines
  }

  /// The word in pieces that each fit the card: the word itself when it fits, else as many
  /// characters as fit in each piece. A piece always holds at least one character.
  private static func pieces(
    of word: Substring,
    measurer: some TextMeasuring,
  ) -> [String] {
    var pieces: [String] = []
    var piece = ""
    for character in word {
      let longer = piece + String(character)
      if piece.isEmpty || fits(longer, measurer: measurer) {
        piece = longer
      } else {
        pieces.append(piece)
        piece = String(character)
      }
    }
    return pieces + [piece]
  }

  private static func fits(
    _ line: String,
    measurer: some TextMeasuring,
  ) -> Bool {
    measurer.size(of: line, role: .note).width <= NoteMetrics.textWidth
  }

  /// The pin between the nearest sides of the card and the item, ending on the item's
  /// outline; none when the card lies over the item.
  private static func pin(
    from card: Rect,
    to item: ShapeOutline,
    lane: RouteLane,
  ) -> ScenePin? {
    guard !card.intersects(item.frame) else {
      return nil
    }

    let points = Route(from: card, to: item.frame, lane: lane).points
    let last = points.count - 1
    return ScenePin(
      start: points[0],
      end: item.outlinePoint(for: points[last], runningTo: points[last - 1]),
    )
  }

  private static func lineHeight(measurer: some TextMeasuring) -> Double {
    measurer.size(of: "", role: .note).height
  }
}
