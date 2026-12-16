import CoreGeometry

extension DiagramValidator {
  /// Checks every stored number: colours finite and from 0 to 1, widths and radius finite
  /// and not negative, positions finite, and shape and figure sides within the allowed range.
  func checkNumbers() throws(DiagramError) {
    for shape in shapes {
      if let field = firstBrokenField(in: shape) {
        throw .numberOutOfRange(
          item: shape.id,
          field: field,
        )
      }
    }

    for connector in connectors {
      if let field = firstBrokenField(in: connector) {
        throw .numberOutOfRange(
          item: connector.id,
          field: field,
        )
      }
    }

    for note in notes where !isValid(note.position) {
      throw .numberOutOfRange(
        item: note.id,
        field: .position,
      )
    }

    for figure in figures {
      if let field = firstBrokenField(in: figure) {
        throw .numberOutOfRange(
          item: figure.id,
          field: field,
        )
      }
    }
  }

  private func firstBrokenField(in figure: DiagramFigure) -> NumberField? {
    if !isValid(figure.position) {
      return .position
    }

    return isValid(figure.size) ? nil : .size
  }

  private func firstBrokenField(in shape: DiagramShape) -> NumberField? {
    let checks: [(field: NumberField, isValid: Bool)] = [
      (.fill, isValid(shape.fill)),
      (.outlineColor, isValid(shape.outline.color)),
      (.outlineWidth, isValidLength(shape.outline.width)),
      (.cornerRadius, isValidLength(shape.cornerRadius)),
      (.badgeColor, isValid(shape.badge)),
      (.position, isValid(shape.position)),
      (.size, isValid(shape.size)),
    ]

    return checks.first { !$0.isValid }?.field
  }

  private func firstBrokenField(in connector: DiagramConnector) -> NumberField? {
    let checks: [(field: NumberField, isValid: Bool)] = [
      (.lineColor, isValid(connector.line.color)),
      (.lineWidth, isValidLength(connector.line.width)),
      (.badgeColor, isValid(connector.badge)),
    ]

    return checks.first { !$0.isValid }?.field
  }

  private func isValid(_ color: DiagramColor?) -> Bool {
    guard let color else {
      return true
    }

    return isUnitValue(color.red)
      && isUnitValue(color.green)
      && isUnitValue(color.blue)
      && isUnitValue(color.opacity)
  }

  private func isValid(_ badge: DiagramBadge?) -> Bool {
    guard let badge else {
      return true
    }

    return isValid(badge.color)
  }

  private func isValid(_ position: DiagramPosition?) -> Bool {
    guard let position else {
      return true
    }

    return position.point.x.isFinite && position.point.y.isFinite
  }

  private func isValid(_ size: Size?) -> Bool {
    guard let size else {
      return true
    }

    return isValidSide(size.width) && isValidSide(size.height)
  }

  /// Plain comparisons are false for NaN, so NaN is refused along with every value
  /// outside 0 to 1.
  private func isUnitValue(_ value: Double) -> Bool {
    value >= 0 && value <= 1
  }

  private func isValidLength(_ value: Double) -> Bool {
    value.isFinite && value >= 0
  }

  private func isValidSide(_ value: Double) -> Bool {
    value >= Diagram.minimumShapeSide && value <= Diagram.maximumShapeSide
  }
}
