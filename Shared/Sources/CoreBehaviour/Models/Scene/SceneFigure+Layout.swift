import CoreDiagram
import CoreGeometry

extension SceneFigure {
  /// Lays the figure out as a card with its top-left corner at the origin: the picture at the
  /// figure's size, `FigureMetrics.padding` all round it, and on top a strip for the title when the
  /// title is not empty, its one line as wide as the picture and cut there when longer.
  init(
    laying figure: DiagramFigure,
    at origin: Point,
  ) {
    let hasTitle = !figure.title.isEmpty
    let padding = FigureMetrics.padding
    let strip = hasTitle ? FigureMetrics.titleStrip : 0
    let frame = Rect(origin: origin, size: Self.cardSize(of: figure))

    self.init(
      id: figure.id,
      frame: frame,
      pictureFrame: Rect(
        x: origin.x + padding,
        y: origin.y + padding + strip,
        width: figure.size.width,
        height: figure.size.height,
      ),
      title: hasTitle
        ? SceneText(
          text: figure.title,
          role: .subtitle,
          frame: Rect(
            x: origin.x + padding,
            y: origin.y + padding,
            width: figure.size.width,
            height: FigureMetrics.titleHeight,
          ),
          isCentered: false,
          isStruckThrough: false,
        )
        : nil,
    )
  }

  /// A card's size: the picture's size with the padding all round, and the title's strip on top
  /// when the title is not empty. Nothing is measured.
  static func cardSize(of figure: DiagramFigure) -> Size {
    let padding = FigureMetrics.padding * 2
    let strip = figure.title.isEmpty ? 0 : FigureMetrics.titleStrip
    return Size(
      width: figure.size.width + padding,
      height: figure.size.height + padding + strip,
    )
  }
}
