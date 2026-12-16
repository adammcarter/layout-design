import CoreDiagram

/// The one table of values every preset writes and is read back from.
enum Palette {
  static let tintedFillOpacity = 0.12
  static let tintedOutlineOpacity = 0.22

  /// A colour from 8-bit components, each over 255.
  static func color(
    red: Int,
    green: Int,
    blue: Int,
    opacity: Double,
  ) -> DiagramColor {
    DiagramColor(
      red: Double(red) / 255,
      green: Double(green) / 255,
      blue: Double(blue) / 255,
      opacity: opacity,
    )
  }

  // MARK: Shapes

  static func form(for preset: ShapePreset) -> ShapeForm {
    switch preset {
    case .person, .client, .service, .datastore, .queue, .external, .component, .rectangle,
         .rounded:
      .rectangle
    case .group:
      .frame
    case .ellipse:
      .ellipse
    case .diamond:
      .diamond
    case .text:
      .textOnly
    }
  }

  static func cornerRadius(for preset: ShapePreset) -> Double {
    switch preset {
    case .person, .client, .service, .datastore, .queue, .external, .component, .rounded:
      12
    case .group:
      16
    case .rectangle:
      4
    case .ellipse, .diamond, .text:
      0
    }
  }

  static func icon(for preset: ShapePreset) -> DiagramIcon? {
    switch preset {
    case .person:
      .person
    case .client:
      .window
    case .service:
      .hexagon
    case .datastore:
      .cylinder
    case .queue:
      .tray
    case .external:
      .cloud
    case .component:
      .puzzle
    case .group, .rectangle, .rounded, .ellipse, .diamond, .text:
      nil
    }
  }

  /// The tint a kind saves on its shape. A group and a plain shape have none: they save no
  /// colour, and the app draws them in its own.
  static func tint(for preset: ShapePreset) -> Tint? {
    switch preset {
    case .person:
      .pink
    case .client:
      .blue
    case .service:
      .teal
    case .datastore:
      .green
    case .queue:
      .orange
    case .component:
      .purple
    case .external:
      .gray
    case .group, .rectangle, .rounded, .ellipse, .diamond, .text:
      nil
    }
  }

  /// The fill a preset saves: its tint, or none for a group and a plain shape.
  static func fill(for preset: ShapePreset) -> DiagramColor? {
    guard let tint = tint(for: preset) else {
      return nil
    }

    return fill(for: tint)
  }

  /// The outline a preset saves: in its tint, or with no colour for a group and a plain
  /// shape.
  static func outline(for preset: ShapePreset) -> DiagramStroke {
    guard let tint = tint(for: preset) else {
      return DiagramStroke(
        color: nil,
        width: 1,
        pattern: .solid,
      )
    }

    return outline(for: tint)
  }

  static func fill(for tint: Tint) -> DiagramColor {
    tint.color(opacity: tintedFillOpacity)
  }

  static func outline(for tint: Tint) -> DiagramStroke {
    DiagramStroke(
      color: tint.color(opacity: tintedOutlineOpacity),
      width: 1,
      pattern: .solid,
    )
  }

  static func tint(for name: ColorName) -> Tint {
    switch name {
    case .gray:
      .gray
    case .blue:
      .blue
    case .green:
      .green
    case .yellow:
      .yellow
    case .orange:
      .orange
    case .red:
      .red
    case .purple:
      .purple
    }
  }

  // MARK: Connectors

  static func line(for preset: ConnectorPreset) -> DiagramStroke {
    switch preset {
    case .sync, .plain:
      DiagramStroke(color: nil, width: 1.25, pattern: .solid)
    case .async:
      DiagramStroke(color: nil, width: 1.25, pattern: .dashed)
    case .data:
      DiagramStroke(color: nil, width: 2.25, pattern: .solid)
    case .depends:
      DiagramStroke(color: nil, width: 1.25, pattern: .dotted)
    }
  }

  static func endHead(for preset: ConnectorPreset) -> ConnectorHead {
    switch preset {
    case .sync, .async, .data, .plain:
      .filled
    case .depends:
      .open
    }
  }

  // MARK: Badges

  static func badge(for preset: BadgePreset) -> DiagramBadge {
    switch preset {
    case .new:
      DiagramBadge(text: "NEW", color: Tint.green.color(opacity: 1))
    case .changed:
      DiagramBadge(text: "CHANGED", color: Tint.orange.color(opacity: 1))
    case .removed:
      DiagramBadge(text: "REMOVED", color: Tint.red.color(opacity: 1))
    }
  }
}
