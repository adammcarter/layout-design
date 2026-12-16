import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A canvas in a window that is never shown, over a diagram whose texts are edited in place by
/// a real session, shown after every report as a window shows it, with what it reports kept in
/// order.
@MainActor
final class TextStage {
  let window: KeyStageWindow
  let canvas: CanvasScrollView
  private(set) var diagram: Diagram
  let measurer = CoreTextMeasurer()

  /// The session the canvas's reports go to, once an edit has begun.
  private(set) var session = CanvasSession()

  /// What the canvas told, in order: "text" for a text edit ending, "pressed" and so on for
  /// the pointer.
  private(set) var told: [String] = []

  /// How each text edit ended, in order.
  private(set) var reports: [TextEditOutcome] = []

  /// Every change of the text the canvas reported, in order.
  private(set) var changes: [String] = []

  /// A canvas of the size over the diagram, by default `diagram()`, at the zoom, in the
  /// appearance, in a window that says it is the key window, unless it is told not to be.
  init(
    _ diagram: Diagram? = nil,
    zoom: CGFloat = 1,
    isDark: Bool = false,
    isKey: Bool = true,
    size: CGSize = CGSize(width: 800, height: 600),
  ) throws {
    let diagram = try diagram ?? Self.diagram()
    self.diagram = diagram
    canvas = CanvasScrollView.laidOut(
      scene: DiagramScene(diagram: diagram, measurer: measurer),
      in: size,
    )
    let frame = CGRect(origin: .zero, size: size)
    let window = KeyStageWindow(
      contentRect: frame,
      styleMask: [.titled],
      backing: .buffered,
      defer: true,
    )
    window.isKey = isKey
    self.window = window
    window.isReleasedWhenClosed = false
    window.appearance = NSAppearance(named: isDark ? .darkAqua : .aqua)
    window.contentView = canvas
    canvas.magnification = zoom
    canvas.onTextEdit = { [unowned self] outcome in
      take(outcome)
    }
    canvas.onPointer = { [unowned self] input in
      switch input {
      case .pressed: told.append("pressed")
      case .moved: told.append("moved")
      case .released: told.append("released")
      case .doubleClicked: told.append("doubleClicked")
      }
    }
  }

  /// Box `a` titled "Orders" and box `b`, 160 by 50, 300 apart; `a--b` labelled "calls"; and
  /// `note-1` of two lines under `a`; all placed by a person.
  static func diagram() throws -> Diagram {
    let boxes = try DragStage.boxes(["a": Point(x: 0, y: 0), "b": Point(x: 300, y: 0)])
    var shape = try #require(boxes.shapes.first)
    shape.title = "Orders"
    shape.size = Size(width: 160, height: 50)
    return try boxes.applying([
      .changeShape(shape),
      .addConnector(
        DiagramConnector(
          id: ItemIdentifier(validating: "a--b"),
          from: ItemIdentifier(validating: "a"),
          to: ItemIdentifier(validating: "b"),
          label: "calls",
          subtitle: "",
          line: DiagramStroke(color: nil, width: 1, pattern: .solid),
          startHead: nil,
          endHead: .filled,
          badge: nil,
          isCrossedOut: false,
          presetName: nil,
        ),
      ),
      .addNote(
        DiagramNote(
          id: ItemIdentifier(validating: "note-1"),
          text: "first\nsecond",
          pinnedTo: nil,
          position: DiagramPosition(point: Point(x: 0, y: 120), isPlacedByPerson: true),
        ),
      ),
    ])
  }

  /// `diagram()` with box `i`, titled "Payments" with an icon, and the group `g` titled
  /// "Group", 200 by 120, holding nothing, and the note of three lines; all placed by a person.
  static func richDiagram() throws -> Diagram {
    let plain = try diagram()
    var note = try #require(plain.notes.first)
    note.text = "first line\nsecond\nthird"
    return try plain.applying([
      .changeNote(note),
      .addShape(shape("i", title: "Payments", icon: .hexagon, at: Point(x: 0, y: 260))),
      .addShape(
        shape(
          "g",
          form: .frame,
          title: "Group",
          at: Point(x: 300, y: 260),
          size: Size(width: 200, height: 120),
        ),
      ),
    ])
  }

  /// A shape with a flat fill, placed by a person at the point.
  private static func shape(
    _ name: String,
    form: ShapeForm = .rectangle,
    title: String,
    icon: DiagramIcon? = nil,
    at point: Point,
    size: Size? = nil,
  ) throws -> DiagramShape {
    try DiagramShape(
      id: ItemIdentifier(validating: name),
      form: form,
      title: title,
      subtitle: "",
      detail: "",
      icon: icon,
      fill: DiagramColor(red: 0.2, green: 0.4, blue: 0.9, opacity: 0.12),
      outline: DiagramStroke(color: nil, width: 1, pattern: .solid),
      cornerRadius: 12,
      badge: nil,
      isCrossedOut: false,
      container: nil,
      position: DiagramPosition(point: point, isPlacedByPerson: true),
      size: size,
      presetName: nil,
    )
  }

  /// The scene of the diagram.
  func scene(of diagram: Diagram? = nil) -> DiagramScene {
    DiagramScene(diagram: diagram ?? self.diagram, measurer: measurer)
  }

  /// The point a double-click on the named item lands on: a shape's middle, a group's inside
  /// below its title, a note's card or a label's pill.
  func point(on name: String) throws -> Point {
    let base = scene()
    if let shape = base.shapes.first(where: { $0.id.rawValue == name }) {
      return shape.form == .frame
        ? Point(x: shape.frame.center.x, y: shape.frame.maxY - 10)
        : shape.frame.center
    }
    return try base.notes.first { $0.id.rawValue == name }?.frame.center
      ?? #require(base.connectors.first { $0.id.rawValue == name }?.label).frame.center
  }

  /// The editor for an edit of the named item's text, begun by a double-click on it, over the
  /// scene of the diagram.
  func editor(
    for name: String,
    over diagram: Diagram? = nil,
  ) throws -> SceneTextEditor {
    var session = CanvasSession()
    try start(name, in: &session)
    let edit = try #require(session.textEdit)
    return try #require(scene(of: diagram).textEditor(for: edit, measurer: measurer))
  }

  /// Begins an edit of the named item's text with a double-click on it, and shows it as a
  /// window does.
  @discardableResult
  func edit(_ name: String) throws -> SceneTextEditor {
    var session = CanvasSession()
    try start(name, in: &session)
    self.session = session
    show()
    return try #require(canvas.scene.textEditor)
  }

  /// A click on the named item, then a double-click there.
  private func start(
    _ name: String,
    in session: inout CanvasSession,
  ) throws {
    let base = scene()
    let point = try point(on: name)
    session.handle(.pressed(point: point, slop: 3, extending: false), on: base, of: diagram)
    session.handle(.released(point: point), on: base, of: diagram)
    session.handle(.doubleClicked(point: point, slop: 3), on: base, of: diagram)
    try #require(session.textEdit?.item.rawValue == name)
  }

  /// The canvas reported on the text edit: the session takes it and the canvas shows the
  /// result.
  private func take(_ outcome: TextEditOutcome) {
    if case let .changed(text) = outcome {
      changes.append(text)
    } else {
      reports.append(outcome)
      told.append("text")
    }
    session.endTextEdit(outcome, on: diagram)
    show()
  }

  /// Shows the diagram as the session shows it, with the editor of its edit, if any, as a
  /// window does, with nothing selected.
  private func show() {
    let base = scene(of: session.shown(diagram))
    canvas.scene = base.showing(textEditor: base.textEditor(
      for: session.textEdit,
      measurer: measurer,
    ))
  }

  /// The window stops being the key window, as when the person turns to another, and says so.
  func resignKey() {
    window.isKey = false
    NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: window)
  }

  /// The window becomes the key window again, and says so.
  func becomeKey() {
    window.isKey = true
    NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: window)
  }

  /// The diagram changes outside the window, as the store hands it over: the session follows
  /// it and the canvas shows it.
  func change(to diagram: Diagram) {
    self.diagram = diagram
    session.follow(diagram)
    show()
  }

  /// The store saves the edit awaiting its save and answers with the saved diagram.
  func answer() throws {
    diagram = try diagram.applying(session.edits(on: diagram))
    session.follow(diagram)
    session.settle()
    show()
  }

  /// The store refuses the edit awaiting its save: the session settles, and the canvas shows the
  /// stored diagram.
  func refuse() {
    session.settle()
    show()
  }

  /// Every text control over the drawing.
  var controls: [NSTextView] {
    canvas.drawing.subviews.compactMap { $0 as? NSTextView }
  }

  /// The one text control.
  func control() throws -> NSTextView {
    try #require(controls.count == 1)
    return try #require(controls.first)
  }

  /// Types the text in place of what is selected.
  func type(_ text: String) throws {
    let control = try control()
    control.insertText(text, replacementRange: control.selectedRange())
  }

  /// Types the text one character at a time, in place of what is selected first.
  func typeEach(_ text: String) throws {
    for character in text {
      try type(String(character))
    }
  }

  /// The control does the command, as a key bound to it does.
  func command(_ selector: Selector) throws {
    try control().doCommand(by: selector)
  }

  /// Where a rectangle of the scene lies in the drawing's own points.
  func drawingRect(of rect: Rect) -> CGRect {
    CanvasArea.viewRect(of: rect, in: canvas.scene)
  }

  /// The drawing as pixels, at the canvas's zoom: one pixel for each point it takes on screen.
  func picture() throws -> StagePicture {
    let drawing = canvas.drawing
    let zoom = canvas.magnification
    let rep = try #require(
      NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int((drawing.bounds.width * zoom).rounded(.up)),
        pixelsHigh: Int((drawing.bounds.height * zoom).rounded(.up)),
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0,
      ),
    )
    rep.size = drawing.bounds.size
    drawing.cacheDisplay(in: drawing.bounds, to: rep)
    let data = try #require(rep.bitmapData)
    return StagePicture(
      width: rep.pixelsWide,
      height: rep.pixelsHigh,
      bytesPerRow: rep.bytesPerRow,
      bytes: Array(UnsafeBufferPointer(start: data, count: rep.bytesPerRow * rep.pixelsHigh)),
    )
  }

  /// A left button event at a point of the drawing, in its own points.
  func event(
    _ type: NSEvent.EventType,
    atDrawing point: CGPoint,
    clickCount: Int = 1,
  ) throws -> NSEvent {
    try #require(
      NSEvent.mouseEvent(
        with: type,
        location: canvas.drawing.convert(point, to: nil),
        modifierFlags: [],
        timestamp: 0,
        windowNumber: window.windowNumber,
        context: nil,
        eventNumber: 0,
        clickCount: clickCount,
        pressure: 1,
      ),
    )
  }
}
