import CoreDiagram

/// A word for a notation a figure's source is written in.
///
/// A figure made from a preset carries the preset's word as its notation, which is how the
/// notation is read back.
public enum FigurePreset: Hashable, Sendable, CaseIterable {
  /// Mermaid text, drawn as one picture.
  case mermaid

  /// The preset's word, the same as its case name.
  public var word: String {
    String(describing: self)
  }

  /// The preset the figure's notation names, or nil when its notation is not in this list.
  public init?(describing figure: DiagramFigure) {
    guard let preset = Self.allCases.first(where: { $0.word == figure.notation.rawValue }) else {
      return nil
    }

    self = preset
  }

  /// The notation the preset's word names.
  ///
  /// - Throws: `DiagramError.invalidFigureNotation` if the word is not a well-formed notation,
  ///   which no preset's word is.
  public func notation() throws(DiagramError) -> FigureNotation {
    try FigureNotation(validating: word)
  }
}
