import CoreDiagram
import CoreGeometry

/// What one window's canvas is doing with the person's pointer: which shapes, connectors and
/// notes are selected, and the press under way. There is one per window, and it is never
/// saved.
public struct CanvasSession: Equatable, Sendable {
  /// A press from the button going down until it comes up.
  private struct Press: Equatable, Sendable {
    let point: Point
    let slop: Double

    /// The selected shape, connector or note the press landed on without Shift: a click on
    /// it, not a drag, leaves only it selected when the button comes up.
    let narrowsTo: ItemIdentifier?

    /// Whether letting go at the point keeps within the slop of the press.
    func isClick(endingAt end: Point) -> Bool {
      let across = end.x - point.x
      let down = end.y - point.y
      return across * across + down * down <= slop * slop
    }
  }

  /// The selected shapes, connectors, notes and figures.
  public internal(set) var selection: Set<ItemIdentifier> = []

  /// The selection box the person is drawing, in the scene's units, from the press to the
  /// pointer in any direction: there once the pointer has gone further than the slop from a
  /// press on empty canvas, and gone at the release.
  public var selectionBox: Rect? {
    sweep?.box
  }

  /// The guides of the drag under way, in the scene's units: one for each axis on which the
  /// shapes it moves are clicked into line with another shape, while the button is down.
  /// None at rest, during a resize or a selection box, and once the drag is let go.
  public var guides: [SceneGuide] {
    press == nil ? [] : drag?.guides ?? []
  }

  /// Whether a drag has been dropped and the store has not answered yet. Its items stay
  /// where it left them until `settle()`, and a press in the meantime is ignored.
  public internal(set) var isAwaitingSave = false

  private var press: Press?

  /// The drag of the shape or note the press landed on, from the press until it is dropped
  /// with nothing to save, or settled.
  var drag: ItemDrag?

  /// The selection box drawn from a press on empty canvas, until the release.
  private var sweep: SelectionSweep?

  /// The resize of the one selected shape by the handle the press landed on, from the press
  /// until it is let go with nothing to save, or settled.
  var resize: ShapeResize?

  /// The arrow being drawn from the dot the press landed on, from the press until it is let
  /// go with nothing to save, or settled.
  var linking: ShapeLink?

  /// Whether the button is down after a press that was not ignored.
  var isPressing: Bool {
    press != nil
  }

  /// The connector an arrow drawn from a shape's dot is made from: its id and its two ends
  /// are replaced, and everything else is kept. With none, an arrow can be drawn but is
  /// never saved.
  public var linkTemplate: DiagramConnector?

  /// What a drag of shapes and figures clicks into, read when the drag begins, so a change
  /// applies from the next drag: other shapes' lines and no grid unless changed.
  public var snapRules = SnapRules(snapsToBoxes: true, grid: nil)

  /// The text being edited in place, from a double-click on an item until the person ends
  /// the edit with nothing to save, or its save is settled.
  public internal(set) var textEdit: TextEdit?

  /// A session with nothing selected and no press under way.
  public init() {}

  /// Takes one step of the pointer over the scene of the stored diagram. A press on an item
  /// (`DiagramScene.item(at:reach:)`, a connector's line hit within twice the slop) selects only
  /// it, or, with `extending`, adds it or takes it away; a press on one already selected waits for
  /// the button to come up, and a click there leaves only it selected. A press on empty canvas
  /// clears the selection unless it is extending. A press on a shape, a note or a figure starts a
  /// drag of it, or of the whole selection when it is selected: once the pointer has gone further
  /// than the slop, they follow it, and letting go there drops them, to be saved; a selected
  /// connector is never dragged, and follows its shapes. Past the slop, a drag that moves shapes
  /// clicks into line (`DragSnap`): on each axis, when a line of the frame round them comes within
  /// twice the slop of a line of a shape it does not move and that holds none of them, the travel
  /// is changed to put the two exactly in line, worked out afresh at every step, and `guides` shows
  /// the line. A press on a connector starts no drag. A press on empty canvas starts a selection
  /// box: once the pointer has gone further than the slop, the selection is what the box takes,
  /// added to what was selected before when the press was extending, worked out again at every
  /// step; the release ends the box and keeps the selection. A press within reach of a handle of
  /// the one selected shape (`DiagramScene.selecting(_:)`), twice the slop but never more than a
  /// quarter of the box's shorter side, is taken before anything under it and starts a resize,
  /// changing no selection: once the pointer has gone further than the slop, the handle's sides
  /// follow it, and letting go there drops the new size, to be saved. A move, and a release with no
  /// press before it, change nothing, and a press while a drop awaits its save is ignored. A press
  /// within twice the slop of the centre of the dot of the one selected shape
  /// (`DiagramScene.selecting(_:)`), which stands six slops out from its side, is taken before
  /// anything under it but a handle and starts an arrow, changing no selection: from the first move
  /// `link` shows a line from the dot's centre to the pointer and the shape under the pointer,
  /// looking through notes' cards and connectors, that is not the shape the arrow starts at;
  /// letting go over such a shape drops an arrow to it, made from `linkTemplate`, to be saved, and
  /// letting go anywhere else ends it.
  public mutating func handle(
    _ input: PointerInput,
    on scene: DiagramScene,
    of diagram: Diagram,
  ) {
    switch input {
    case let .pressed(point, slop, extending):
      guard !isAwaitingSave, textEdit == nil else {
        return
      }

      pressed(
        at: point,
        slop: slop,
        extending: extending,
        on: scene,
        of: diagram,
      )
    case let .moved(point):
      if press != nil {
        drag?.move(to: point)
        resize?.move(to: point)
        linking?.move(to: point, on: scene)
        drawSelectionBox(to: point, on: scene)
      }
    case let .released(point):
      released(at: point, on: scene, of: diagram)
    case let .doubleClicked(point, slop):
      guard !isAwaitingSave, textEdit == nil else {
        return
      }

      startTextEdit(at: point, slop: slop, on: scene, of: diagram)
    }
  }

  /// Keeps up with the stored diagram: a shape, connector, note or figure that is no longer in it
  /// leaves the selection and what a selection box keeps, and a press on it is forgotten. When the
  /// item a drag began on is gone, the drag ends and the rest of that gesture does nothing; any
  /// other item gone from it is left out of it. When the shape an arrow is drawn from is gone, the
  /// arrow ends; when the shape it would end at is gone, it has no target until the pointer moves
  /// again.
  public mutating func follow(_ diagram: Diagram) {
    let items = Set(
      diagram.shapes.map(\.id) + diagram.connectors.map(\.id) + diagram.notes.map(\.id)
        + diagram.figures.map(\.id),
    )
    selection.formIntersection(items)
    sweep?.kept.formIntersection(items)
    if let narrowsTo = press?.narrowsTo, !items.contains(narrowsTo) {
      press = nil
    }
    if let drag, !items.contains(drag.pressed) {
      self.drag = nil
      press = nil
    }
    if let resize, !items.contains(resize.shape) {
      self.resize = nil
      press = nil
    }
    if let linking, !items.contains(linking.source) {
      self.linking = nil
      press = nil
    }
    if let target = linking?.target, !items.contains(target) {
      linking?.target = nil
    }
    if let textEdit, !items.contains(textEdit.item) {
      self.textEdit = nil
    }
  }

  private mutating func pressed(
    at point: Point,
    slop: Double,
    extending: Bool,
    on scene: DiagramScene,
    of diagram: Diagram,
  ) {
    drag = nil
    resize = nil
    linking = nil
    guard
      !grabHandle(at: point, slop: slop, on: scene),
      !grabDot(at: point, slop: slop, on: scene)
    else {
      return
    }

    let item = scene.item(at: point, reach: 2 * slop)
    sweep = item == nil
      ? SelectionSweep(start: point, slop: slop, kept: extending ? selection : [])
      : nil
    let isSelected = item.map { item in
      selection.contains(item)
    } ?? false
    press = Press(
      point: point,
      slop: slop,
      narrowsTo: isSelected && !extending ? item : nil,
    )

    guard let item else {
      if !extending {
        selection = []
      }
      return
    }

    if extending {
      if selection.remove(item) == nil {
        selection.insert(item)
      }
    } else if !isSelected {
      selection = [item]
    }

    guard !scene.connectors.contains(where: { $0.id == item }) else {
      return
    }

    let dragged = selection.contains(item) ? selection : [item]
    drag = ItemDrag(
      pressed: item,
      dragged: dragged,
      start: point,
      slop: slop,
      origins: Self.origins(in: scene),
      snap: DragSnap(dragging: dragged, on: scene, of: diagram, rules: snapRules),
    )
  }

  /// Starts a resize when the point is within reach of a handle of the selection, and says
  /// whether it did. The reach is twice the slop, but never more than a quarter of the
  /// shorter side of the box's frame, so the middle half of a box is always the box.
  private mutating func grabHandle(
    at point: Point,
    slop: Double,
    on scene: DiagramScene,
  ) -> Bool {
    guard let hit = handle(at: point, slop: slop, on: scene) else {
      return false
    }

    let shape = hit.shape

    sweep = nil
    press = Press(point: point, slop: slop, narrowsTo: nil)
    resize = ShapeResize(
      shape: shape.id,
      edge: hit.handle.edge,
      frame: shape.frame,
      start: point,
      slop: slop,
      origins: Self.origins(in: scene),
    )
    return true
  }

  /// Starts an arrow when the point is within twice the slop of the centre of the dot of the
  /// selection, six slops out from its side, and says whether it did.
  private mutating func grabDot(
    at point: Point,
    slop: Double,
    on scene: DiagramScene,
  ) -> Bool {
    guard let hit = dot(at: point, slop: slop, on: scene) else {
      return false
    }

    let centre = hit.centre

    sweep = nil
    press = Press(point: point, slop: slop, narrowsTo: nil)
    linking = ShapeLink(
      source: hit.dot.shape,
      start: centre,
      origins: Self.origins(in: scene),
    )
    return true
  }

  /// The handle of the selection within reach of the point, and its shape: twice the slop,
  /// but never more than a quarter of the shorter side of the box's frame.
  func handle(
    at point: Point,
    slop: Double,
    on scene: DiagramScene,
  ) -> (shape: SceneShape, handle: SceneHandle)? {
    let marked = scene.selecting(selection)
    guard
      !marked.handles.isEmpty,
      let shape = marked.shapes.first(where: \.isSelected),
      let handle = marked.handle(
        at: point,
        reach: min(2 * slop, min(shape.frame.size.width, shape.frame.size.height) / 4),
      )
    else {
      return nil
    }

    return (shape, handle)
  }

  /// The dot of the selection, six slops out from its side, and its centre, when the point is
  /// within twice the slop of that centre.
  func dot(
    at point: Point,
    slop: Double,
    on scene: DiagramScene,
  ) -> (dot: SceneLinkDot, centre: Point)? {
    guard let dot = scene.selecting(selection).linkDot else {
      return nil
    }

    let centre = dot.centre(outBy: ShapeLink.dotDistance * slop)
    let across = point.x - centre.x
    let down = point.y - centre.y
    let reach = ShapeLink.reach * slop
    guard across * across + down * down <= reach * reach else {
      return nil
    }

    return (dot, centre)
  }

  /// Every shape's frame origin and every note's and figure's card origin in the scene.
  static func origins(in scene: DiagramScene) -> [ItemIdentifier: Point] {
    let shapeOrigins = scene.shapes.map { shape in
      (shape.id, shape.frame.origin)
    }
    let cardOrigins = scene.notes.map { note in
      (note.id, note.frame.origin)
    } + scene.figures.map { figure in
      (figure.id, figure.frame.origin)
    }
    return Dictionary(shapeOrigins + cardOrigins, uniquingKeysWith: { first, _ in first })
  }

  /// Draws the selection box on to the point, once past the slop, and selects what was kept
  /// and what the box takes now.
  private mutating func drawSelectionBox(
    to point: Point,
    on scene: DiagramScene,
  ) {
    sweep?.move(to: point)
    guard let sweep, let box = sweep.box else {
      return
    }

    selection = sweep.kept.union(scene.items(touchedBy: box))
  }

  private mutating func released(
    at point: Point,
    on scene: DiagramScene,
    of diagram: Diagram,
  ) {
    guard let press else {
      return
    }

    self.press = nil
    sweep = nil
    if let item = press.narrowsTo, press.isClick(endingAt: point) {
      selection = [item]
    }

    drag?.move(to: point)
    resize?.move(to: point)
    linking?.drop(at: point, on: scene)
    if edits(on: diagram).isEmpty {
      drag = nil
      resize = nil
      linking = nil
    } else {
      isAwaitingSave = true
    }
  }
}
