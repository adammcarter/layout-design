import AppKit
import CanvasRender
import CoreBehaviour

/// The system's text view the canvas puts over the text of an item being edited in place. The
/// painter goes on drawing the text; the view lays the same text out in the same place, in the
/// painter's font and line height, with no insets, and draws it in no colour, so what shows is
/// the painter's glyphs with the view's caret, in the accent colour, and its selection, the
/// accent colour at 30% over them. It is made when the scene gains an editor, with all its text
/// selected and the keyboard's focus; as the text is typed it reports each change, and it is
/// moved, never made again, each time the scene's editor moves; it goes when the scene's editor
/// goes, and hands the focus back to the canvas, unless another view has taken it or the window
/// is no longer the key window. Return, or the view losing the focus, reports the text; Escape
/// reports a cancel; each edit reports its ending once. A note's view wraps at its editor's
/// width, breaking lines only where the engine does, and takes Option-Return as a line break;
/// any other view holds one line, never wraps, and takes a pasted line break as a space. The
/// view is always as big as its text, and a little wider, so the text never scrolls or clips in
/// it. Its undo is its own, gone with it. While its window is
/// not the key window it shows no selection, since AppKit would draw its own opaque one over
/// the painted glyphs: the selection is held, with the caret at its end, until the window is
/// key again, and a view made in a window that is not key has all its text selected then.
@MainActor
final class CanvasTextEditing: NSObject, NSTextViewDelegate {
  /// How much wider than its text the view is, so the caret after the last glyph shows.
  static let caretRoom: CGFloat = 2

  /// How strong the accent colour of the selection is over the painted text.
  static let selectionOpacity: CGFloat = 0.3

  /// Told of every change of the text, and once how each edit ended.
  var onTextEdit: ((TextEditOutcome) -> Void)?

  /// The view, while the scene has an editor.
  private(set) var control: NSTextView?

  /// The editor the view was made for, as the scene last showed it.
  private var shown: SceneTextEditor?

  /// The drawing the view is in, and the scene's units shifted into the drawing's points.
  private weak var drawing: SceneDrawingView?

  /// Whether the view's edit has reported how it ended.
  private var hasReported = false

  /// What the view's typing can take back, while the view is there.
  private var undo = UndoManager()

  /// Where the view may break its lines.
  private let wordBreaks = WordBreaks()

  /// The selection the view had when its window stopped being the key window, put back when
  /// the window is key again; none once the text changes.
  private var heldSelection: NSRange?

  /// The window whose turns as the key window the view follows.
  private weak var followedWindow: NSWindow?

  /// Shows the scene's editor over the drawing: a new view for a new edit, the same view moved
  /// for the same one, whatever else in the scene changed, or no view when it has none.
  func show(
    _ editor: SceneTextEditor?,
    in drawing: SceneDrawingView,
  ) {
    guard let editor else {
      removeControl()
      return
    }

    if let control, let shown, shown.item == editor.item, shown.role == editor.role {
      self.shown = editor
      fit(control)
      return
    }

    removeControl()
    let control = Self.makeControl(for: editor)
    control.delegate = self
    control.layoutManager?.delegate = wordBreaks
    drawing.addSubview(control)
    self.control = control
    self.drawing = drawing
    shown = editor
    hasReported = false
    undo = UndoManager()
    fit(control)
    if let window = drawing.window, window.makeFirstResponder(control) {
      control.selectAll(nil)
      follow(window)
      if !window.isKeyWindow {
        holdSelection()
      }
    }
  }

  func textView(
    _: NSTextView,
    doCommandBy commandSelector: Selector,
  ) -> Bool {
    switch commandSelector {
    case #selector(NSResponder.cancelOperation(_:)):
      report(.cancelled)
      return true
    case #selector(NSResponder.insertNewlineIgnoringFieldEditor(_:)):
      return shown?.allowsLineBreaks != true
    default:
      return false
    }
  }

  /// A text of one line takes a line break, as one pasted, as a space.
  func textView(
    _ textView: NSTextView,
    shouldChangeTextIn range: NSRange,
    replacementString text: String?,
  ) -> Bool {
    guard shown?.allowsLineBreaks == false, let text, text.contains(where: \.isNewline) else {
      return true
    }

    let line = String(text.map { character in
      character.isNewline ? " " : character
    })
    textView.insertText(line, replacementRange: range)
    return false
  }

  func textDidChange(_: Notification) {
    guard let control, !hasReported else {
      return
    }

    heldSelection = nil
    fit(control)
    onTextEdit?(.changed(text: control.string))
  }

  func textDidEndEditing(_: Notification) {
    guard let control else {
      return
    }

    report(.ended(text: control.string))
  }

  func undoManager(for _: NSTextView) -> UndoManager? {
    undo
  }

  /// Tells how the edit ended, the first time only.
  private func report(_ outcome: TextEditOutcome) {
    guard !hasReported else {
      return
    }

    hasReported = true
    onTextEdit?(outcome)
  }

  /// Takes the view away without it reporting anything more. The canvas takes the focus back
  /// in the key window when the view still has it, or gave it up to the window itself, as Return
  /// does; never when another view has taken it.
  private func removeControl() {
    guard let control else {
      return
    }

    hasReported = true
    if let window = control.window,
       window.firstResponder === control || window.firstResponder === window
    {
      window.makeFirstResponder(window.isKeyWindow ? drawing?.enclosingScrollView : nil)
    }
    stopFollowingWindow()
    control.delegate = nil
    control.removeFromSuperview()
    undo.removeAllActions()
    self.control = nil
    shown = nil
  }

  /// Follows the window's turns as the key window while the view is there.
  private func follow(_ window: NSWindow) {
    followedWindow = window
    let center = NotificationCenter.default
    center.addObserver(
      self,
      selector: #selector(windowDidResignKey(_:)),
      name: NSWindow.didResignKeyNotification,
      object: window,
    )
    center.addObserver(
      self,
      selector: #selector(windowDidBecomeKey(_:)),
      name: NSWindow.didBecomeKeyNotification,
      object: window,
    )
  }

  /// Stops following the window, and forgets any selection held for it.
  private func stopFollowingWindow() {
    let center = NotificationCenter.default
    center.removeObserver(self, name: NSWindow.didResignKeyNotification, object: followedWindow)
    center.removeObserver(self, name: NSWindow.didBecomeKeyNotification, object: followedWindow)
    followedWindow = nil
    heldSelection = nil
  }

  @objc
  private func windowDidResignKey(_: Notification) {
    holdSelection()
  }

  @objc
  private func windowDidBecomeKey(_: Notification) {
    guard let control, let range = heldSelection else {
      return
    }

    heldSelection = nil
    control.setSelectedRange(range)
  }

  /// Holds the view's selection and leaves the caret at its end, so nothing shows selected.
  private func holdSelection() {
    guard let control, heldSelection == nil else {
      return
    }

    let range = control.selectedRange()
    heldSelection = range
    control.setSelectedRange(NSRange(location: NSMaxRange(range), length: 0))
  }

  /// Puts the view where the editor's text lies, as big as its text and the caret's room.
  private func fit(_ control: NSTextView) {
    guard
      let shown,
      let drawing,
      let layout = control.layoutManager,
      let container = control.textContainer
    else {
      return
    }

    layout.ensureLayout(for: container)
    let used = layout.usedRect(for: container)
    let line = CanvasArea.viewRect(of: shown.frame, in: drawing.scene)
    let frame = CGRect(
      x: line.minX,
      y: line.minY,
      width: max(line.width, used.maxX) + Self.caretRoom,
      height: max(line.height, used.maxY),
    )
    if control.frame != frame {
      control.frame = frame
    }
  }

  /// The system's text view for the editor, laying out its text as the painter does.
  private static func makeControl(for editor: SceneTextEditor) -> NSTextView {
    let control = NSTextView(usingTextLayoutManager: false)
    control.isFieldEditor = true
    control.isRichText = false
    control.importsGraphics = false
    control.writingToolsBehavior = .none
    control.allowsUndo = true
    control.drawsBackground = false
    control.isHorizontallyResizable = false
    control.isVerticallyResizable = false
    control.textContainerInset = .zero
    if let container = control.textContainer {
      container.lineFragmentPadding = 0
      container.widthTracksTextView = false
      container.heightTracksTextView = false
      container.size = CGSize(
        width: editor.allowsLineBreaks ? editor.frame.size.width : .greatestFiniteMagnitude,
        height: .greatestFiniteMagnitude,
      )
    }

    let lineHeight = ScenePainter.lineHeight(of: editor.role)
    let paragraph = NSMutableParagraphStyle()
    paragraph.minimumLineHeight = lineHeight
    paragraph.maximumLineHeight = lineHeight
    paragraph.lineSpacing = editor.lineGap
    paragraph.alignment = .left
    paragraph.lineBreakMode = editor.allowsLineBreaks ? .byWordWrapping : .byClipping
    paragraph.hyphenationFactor = 0
    let attributes: [NSAttributedString.Key: Any] = [
      .font: ScenePainter.font(for: editor.role) as NSFont,
      .foregroundColor: NSColor.clear,
      .paragraphStyle: paragraph,
    ]
    control.defaultParagraphStyle = paragraph
    control.typingAttributes = attributes
    control.textStorage?.setAttributedString(
      NSAttributedString(string: editor.text, attributes: attributes),
    )
    control.insertionPointColor = .controlAccentColor
    control.selectedTextAttributes = [
      .backgroundColor: NSColor.controlAccentColor.withAlphaComponent(selectionOpacity),
    ]
    return control
  }
}
