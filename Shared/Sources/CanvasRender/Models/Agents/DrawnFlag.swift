import CoreDiagram
import CoreGraphics

/// An agent's flag as it is drawn at one moment: each of its lines round an item, with how far
/// it has come from one form to another, how opaque it is and the name tab riding it, if any.
/// What a flag at rest draws, and what a moving one draws part way (`FlagMotion`).
package struct DrawnFlag: Equatable, Sendable {
  /// A name tab, riding the top-left of its line.
  package struct Tab: Equatable, Sendable {
    package var name: String
    package var frame: CGRect
    package var opacity: Double
  }

  /// One line round an item, or on its way to one.
  package struct Line: Equatable, Sendable {
    /// The item the line runs round, or is heading to.
    package var item: ItemIdentifier

    /// How much of each outline the line is drawn with, together 1; more than one while it
    /// passes from one item's form to another's.
    package var forms: [ShapeForm: Double]

    /// Where the line runs.
    package var ring: ScenePainter.RingGeometry

    /// How opaque the line is, from 0 to 1.
    package var opacity: Double

    /// The name tab riding the line, if it bears it.
    package var tab: Tab?
  }

  /// The agent's own id.
  package var agent: String

  /// The agent's colour.
  package var color: AgentFlag.Color

  /// The lines, in the order they are drawn.
  package var lines: [Line]

  /// The rectangles the flag covers, in the scene's units, with room for the line's width and
  /// its smoothing.
  package var areas: [CGRect] {
    lines.flatMap { line in
      let reach = line.ring.width * 1.5
      let ring = line.ring.frame.insetBy(dx: -reach, dy: -reach)
      return [ring] + (line.tab.map { tab in
        [tab.frame.insetBy(dx: -reach, dy: -reach)]
      } ?? [])
    }
  }

  /// Where the flag is drawn and how opaque, whatever its name and colour: where its lines run
  /// and where its tab starts.
  var placement: [Line] {
    lines.map { line in
      var line = line
      line.tab?.name = ""
      line.tab?.frame.size = .zero
      return line
    }
  }
}

extension ShapeForm {
  /// The form whose outline is drawn for this one: a frame and text are drawn as a rectangle.
  var outlineForm: ShapeForm {
    switch self {
    case .ellipse,
         .diamond:
      self
    case .rectangle,
         .frame,
         .textOnly:
      .rectangle
    }
  }
}
