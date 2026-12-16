import CoreBehaviour
import CoreDiagram
import CoreGraphics

extension ScenePainter {
  /// A shape at its look, if it has one, cross-faded from how the scene before drew it if the
  /// change altered it.
  @discardableResult
  func paint(
    _ shape: SceneShape,
    looks: [ItemIdentifier: ItemLook],
    changing: ChangingLooks?,
    in context: CGContext,
  ) -> Bool {
    let old = changing?.partWay(shape.id).flatMap { _ in
      changing?.shape(shape.id)
    }
    let area = Self.layerArea(Self.rects(of: shape) + Self.rects(of: old))
    guard isDrawn(area) else {
      return false
    }

    painting(looks[shape.id], about: shape.frame.center, within: area, in: context) {
      crossFading(
        at: changing?.partWay(shape.id),
        within: area,
        in: context,
        old: old.map { old in
          { paint(old, in: context) }
        },
        new: { paint(shape, in: context) },
      )
    }
    return true
  }

  /// A connector's line and heads at its look, if it has one, cross-faded from the route the
  /// scene before drew if the change altered it; never routed again.
  @discardableResult
  func paintLine(
    of connector: SceneConnector,
    looks: [ItemIdentifier: ItemLook],
    changing: ChangingLooks?,
    in context: CGContext,
  ) -> Bool {
    let old = changing?.partWay(connector.id).flatMap { _ in
      changing?.connector(connector.id)
    }
    let area = Self.layerArea(Self.rects(of: connector) + Self.rects(of: old))
    guard isDrawn(area) else {
      return false
    }

    painting(
      looks[connector.id],
      about: Self.centre(of: connector),
      within: area,
      in: context,
    ) {
      crossFading(
        at: changing?.partWay(connector.id),
        within: area,
        in: context,
        old: old.map { old in
          { paintLine(of: Self.selected(old, as: connector), drawn: 1, in: context) }
        },
        new: { paintLine(of: connector, drawn: looks[connector.id]?.drawn ?? 1, in: context) },
      )
    }
    return true
  }

  /// A connector's label and badge at its look, if it has one, as opaque as its label opacity
  /// makes it, cross-faded from where and how the scene before drew them if the change altered it.
  @discardableResult
  func paintLabel(
    of connector: SceneConnector,
    looks: [ItemIdentifier: ItemLook],
    changing: ChangingLooks?,
    in context: CGContext,
  ) -> Bool {
    let old = changing?.partWay(connector.id).flatMap { _ in
      changing?.connector(connector.id)
    }
    let look = looks[connector.id].map { look in
      ItemLook(opacity: look.opacity * look.labelOpacity, scale: look.scale)
    }
    let area = Self.layerArea(Self.rects(of: connector) + Self.rects(of: old))
    guard isDrawn(area) else {
      return false
    }

    painting(look, about: Self.centre(of: connector), within: area, in: context) {
      crossFading(
        at: changing?.partWay(connector.id),
        within: area,
        in: context,
        old: old.map { old in
          { paintLabel(of: old, in: context) }
        },
        new: { paintLabel(of: connector, in: context) },
      )
    }
    return true
  }

  /// A figure's card with its picture at its look, if it has one, cross-faded from the card the
  /// scene before drew with the picture it was last drawn with, if the change altered it.
  @discardableResult
  func paint(
    _ figure: SceneFigure,
    looks: [ItemIdentifier: ItemLook],
    pictures: [ItemIdentifier: FigurePicture],
    changing: ChangingLooks?,
    in context: CGContext,
  ) -> Bool {
    let old = changing?.partWay(figure.id).flatMap { _ in
      changing?.figure(figure.id)
    }
    let area = Self.layerArea(Self.rects(of: figure) + Self.rects(of: old))
    guard isDrawn(area) else {
      return false
    }

    painting(looks[figure.id], about: figure.frame.center, within: area, in: context) {
      crossFading(
        at: changing?.partWay(figure.id),
        within: area,
        in: context,
        old: old.map { old in
          { paintFigure(old, picture: changing?.pictures[old.id], in: context) }
        },
        new: { paintFigure(figure, picture: pictures[figure.id], in: context) },
      )
    }
    return true
  }

  /// A note's pin, if it has one, at the note's look, cross-faded from the pin the scene before
  /// drew, if any, if the change altered the note.
  @discardableResult
  func paintPin(
    of note: SceneNote,
    looks: [ItemIdentifier: ItemLook],
    changing: ChangingLooks?,
    in context: CGContext,
  ) -> Bool {
    let old = changing?.partWay(note.id).flatMap { _ in
      changing?.note(note.id)?.pin
    }
    guard note.pin != nil || old != nil else {
      return false
    }

    let area = Self.layerArea(Self.rects(of: note) + Self.rects(of: changing?.note(note.id)))
    guard isDrawn(area) else {
      return false
    }

    painting(looks[note.id], about: note.frame.center, within: area, in: context) {
      crossFading(
        at: changing?.partWay(note.id),
        within: area,
        in: context,
        old: old.map { pin in
          { paintPin(pin, in: context) }
        },
        new: note.pin.map { pin in
          { paintPin(pin, in: context) }
        },
      )
    }
    return true
  }

  /// A note's card at its look, if it has one, cross-faded from the card the scene before drew
  /// if the change altered it.
  @discardableResult
  func paintCard(
    of note: SceneNote,
    looks: [ItemIdentifier: ItemLook],
    changing: ChangingLooks?,
    in context: CGContext,
  ) -> Bool {
    let old = changing?.partWay(note.id).flatMap { _ in
      changing?.note(note.id)
    }
    let area = Self.layerArea(Self.rects(of: note) + Self.rects(of: old))
    guard isDrawn(area) else {
      return false
    }

    painting(looks[note.id], about: note.frame.center, within: area, in: context) {
      crossFading(
        at: changing?.partWay(note.id),
        within: area,
        in: context,
        old: old.map { old in
          { paintCard(of: old, in: context) }
        },
        new: { paintCard(of: note, in: context) },
      )
    }
    return true
  }

  /// Paints one part of an item a change altered, part way from how the scene before drew it,
  /// `old`, to how the scene after draws it, `new`. The two are added together in one layer
  /// (plus-lighter), the old at one minus the progress and the new at the progress, so where both
  /// cover a pixel their coverage adds up to what either alone gives and nothing behind shows
  /// through, and where only one does it fades out or in. The layers cover no more than the
  /// area. At 0 the old is painted as it is; with no progress, or at 1, the new is.
  func crossFading(
    at progress: Double?,
    within area: CGRect,
    in context: CGContext,
    old: (() -> Void)?,
    new: (() -> Void)?,
  ) {
    guard let progress else {
      new?()
      return
    }
    guard progress > 0 else {
      old?()
      return
    }

    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.clip(to: area)
    context.beginTransparencyLayer(auxiliaryInfo: nil)
    if let old {
      layer(old, opacity: 1 - progress, in: context)
    }
    context.setBlendMode(.plusLighter)
    if let new {
      layer(new, opacity: progress, in: context)
    }
    context.endTransparencyLayer()
  }

  /// A connector the scene before drew, selected as the one the scene after draws is, so a
  /// cross-fade never changes its colour by selection.
  private static func selected(
    _ old: SceneConnector,
    as new: SceneConnector,
  ) -> SceneConnector {
    var old = old
    old.isSelected = new.isSelected
    return old
  }

  /// What the body paints, as one layer at the opacity.
  private func layer(
    _ body: () -> Void,
    opacity: Double,
    in context: CGContext,
  ) {
    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.setAlpha(opacity)
    context.beginTransparencyLayer(auxiliaryInfo: nil)
    body()
    context.endTransparencyLayer()
  }
}
