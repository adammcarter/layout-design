import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// An emptied text keeps its space: one blank line of its kind, while it is edited and once
/// saved, with the editor on that line and its caret where the first typed glyph is drawn.
struct DiagramSceneEmptyTextTests {
  typealias Emptied = EmptyTextSample.Emptied

  // MARK: Rule 1: a box and a group keep the title's line

  @Test(arguments: EmptyTextSample.boxes)
  func `an emptied box keeps its height, its second line, its icon and its smallest width`(
    emptied: Emptied,
  ) throws {
    let before = try EmptyTextSample.shape(
      emptied.item,
      in: TextSample.scene(of: EmptyTextSample.diagram()),
    )
    let (scene, _) = try EmptyTextSample.editing(emptied)
    let previewed = try EmptyTextSample.shape(emptied.item, in: scene)
    let saved = try EmptyTextSample.shape(emptied.item, in: EmptyTextSample.saved(emptied))
    let smallest = before.form == .diamond ? 140.0 : 120.0

    for shape in [previewed, saved] {
      #expect(shape.frame.origin == before.frame.origin)
      #expect(shape.frame.size.height == before.frame.size.height)
      #expect(shape.frame.size.width >= smallest)
      #expect(shape.icon == before.icon)
      #expect(shape.texts.filter { $0.role == .subtitle }
        == before.texts.filter { $0.role == .subtitle })
      #expect(!shape.texts.contains { $0.role == .title })
    }
  }

  @Test(arguments: EmptyTextSample.boxes + [EmptyTextSample.group])
  func `an emptied box or group is saved as it was previewed`(emptied: Emptied) throws {
    let (scene, _) = try EmptyTextSample.editing(emptied)
    let previewed = try EmptyTextSample.shape(emptied.item, in: scene.showing(textEditor: nil))

    #expect(try previewed == EmptyTextSample.shape(
      emptied.item,
      in: EmptyTextSample.saved(emptied),
    ))
  }

  @Test
  func `an emptied group keeps a strip a short word wide where its name was`() throws {
    let before = try EmptyTextSample.shape("g", in: TextSample.scene(of: EmptyTextSample.diagram()))
    let name = try #require(before.texts.first)
    let (scene, _) = try EmptyTextSample.editing(EmptyTextSample.group)

    for shape in try [
      EmptyTextSample.shape("g", in: scene),
      EmptyTextSample.shape("g", in: EmptyTextSample.saved(EmptyTextSample.group)),
    ] {
      #expect(shape.frame == before.frame)
      let strip = try #require(shape.texts.first)
      #expect(shape.texts.count == 1)
      #expect(strip.role == .frameTitle)
      #expect(strip.text.isEmpty)
      #expect(strip.frame.origin == name.frame.origin)
      #expect(strip.frame.size.height == name.frame.size.height)
      #expect(strip.frame.size.width >= EmptyTextSample.shortWord)
    }
  }

  // MARK: Rule 2: a note keeps a one-line card

  @Test(arguments: EmptyTextSample.notes)
  func `an emptied note keeps a card one line tall and its own width, its pin on its item`(
    emptied: Emptied,
  ) throws {
    let before = try EmptyTextSample.note(
      emptied.item,
      in: TextSample.scene(of: EmptyTextSample.diagram()),
    )
    let (scene, _) = try EmptyTextSample.editing(emptied)
    let previewed = try EmptyTextSample.note(emptied.item, in: scene)
    let savedScene = try EmptyTextSample.saved(emptied)
    let saved = try EmptyTextSample.note(emptied.item, in: savedScene)
    let pinned = try #require(TextSample.note(emptied.item, in: EmptyTextSample.diagram()).pinnedTo)
    let item = try EmptyTextSample.shape(pinned.rawValue, in: savedScene).frame
    let end = try #require(saved.pin?.end)

    #expect(previewed == saved)
    #expect(saved.frame == Rect(origin: before.frame.origin, size: Size(width: 220, height: 33)))
    #expect(saved.texts.isEmpty)
    #expect(Self.isOnEdge(end, of: item))
  }

  /// Whether the point lies on the rectangle's outline, within half a point.
  private static func isOnEdge(
    _ point: Point,
    of rect: Rect,
  ) -> Bool {
    let across = point.x >= rect.minX - 0.5 && point.x <= rect.maxX + 0.5
    let down = point.y >= rect.minY - 0.5 && point.y <= rect.maxY + 0.5
    let onSide = abs(point.x - rect.minX) <= 0.5 || abs(point.x - rect.maxX) <= 0.5
    let onTopOrBottom = abs(point.y - rect.minY) <= 0.5 || abs(point.y - rect.maxY) <= 0.5
    return (onSide && down) || (onTopOrBottom && across)
  }

  // MARK: Rule 3: a label keeps a pill while it is edited

  @Test(arguments: [EmptyTextSample.label, EmptyTextSample.newLabel])
  func `an empty label being edited keeps a one-line pill a short word wide at its point`(
    emptied: Emptied,
  ) throws {
    let before = try EmptyTextSample.connector(
      emptied.item,
      in: TextSample.scene(of: EmptyTextSample.diagram()),
    )
    let (scene, _) = try EmptyTextSample.editing(emptied)
    let connector = try EmptyTextSample.connector(emptied.item, in: scene)
    let pill = try #require(connector.label)
    let line = try #require(pill.texts.first)

    #expect(pill.frame.center == before.labelPoint)
    #expect(pill.frame.size.height == 13 + 4)
    #expect(pill.frame.size.width >= EmptyTextSample.shortWord + 14)
    #expect(pill.texts.count == 1)
    #expect(line.text.isEmpty)
    #expect(line.role == .connectorLabel)
    #expect(connector.points == before.points)
    #expect(try #require(scene.bounds).union(pill.frame) == scene.bounds)
  }

  @Test
  func `a new label starts with the pill an emptied one keeps`() throws {
    let diagram = try EmptyTextSample.diagram()
    var unlabelled = try TextSample.connector("calls", in: diagram)
    unlabelled.label = ""
    let without = try diagram.applying([.changeConnector(unlabelled)])
    let (emptied, _) = try EmptyTextSample.editing(EmptyTextSample.label)
    let (fresh, _) = try EmptyTextSample.editing(
      Emptied(name: "a new label", item: "calls", alignment: .middle, start: .onLine),
      in: without,
      typing: nil,
    )

    let kept = try #require(EmptyTextSample.connector("calls", in: emptied).label)

    #expect(try EmptyTextSample.connector("calls", in: fresh).label == kept)
  }

  @Test
  func `a label ended empty is gone, and the arrow is otherwise as it was`() throws {
    let before = try EmptyTextSample.connector(
      "calls",
      in: TextSample.scene(of: EmptyTextSample.diagram()),
    )
    let saved = try EmptyTextSample.connector(
      "calls",
      in: EmptyTextSample.saved(EmptyTextSample.label),
    )

    #expect(saved.label == nil)
    #expect(saved.points == before.points)
    #expect(saved.labelPoint == before.labelPoint)
    #expect(saved.startHead == before.startHead)
    #expect(saved.endHead == before.endHead)
  }

  // MARK: Rule 4: a text shape keeps a one-line frame while it is edited

  @Test
  func `an emptied text shape keeps a one-line frame a short word wide at its place`() throws {
    let before = try EmptyTextSample.shape("t", in: TextSample.scene(of: EmptyTextSample.diagram()))
    let (scene, _) = try EmptyTextSample.editing(EmptyTextSample.textShape)
    let shape = try EmptyTextSample.shape("t", in: scene)

    #expect(before.frame.size.width < EmptyTextSample.shortWord)
    #expect(shape.frame.origin == before.frame.origin)
    #expect(shape.frame.size.height == 16)
    #expect(shape.frame.size.width >= EmptyTextSample.shortWord)
    #expect(try #require(scene.bounds).union(shape.frame) == scene.bounds)
  }

  // MARK: Rule 5: the editor is the blank line, its caret where the first glyph goes

  @Test(arguments: EmptyTextSample.everyKind)
  func `an empty text's editor lies on its kept space, its caret where the first glyph goes`(
    emptied: Emptied,
  ) throws {
    let (scene, editor) = try EmptyTextSample.editing(emptied)
    let (typedScene, _) = try EmptyTextSample.editing(emptied, typing: "x")
    let glyph = try EmptyTextSample.typedGlyph(of: emptied, in: typedScene)
    let place = switch emptied.alignment {
    case .left:
      glyph.frame.minX
    case .middle:
      glyph.frame.center.x
    }

    #expect(editor.text.isEmpty)
    #expect(editor.frame.size.width > 0)
    #expect(editor.frame.size.height > 0)
    #expect(try EmptyTextSample.isInside(
      editor.frame,
      EmptyTextSample.keptSpace(of: emptied, in: scene),
    ))
    #expect(abs(editor.frame.minX - place) <= 0.5)
    #expect(abs(editor.frame.minY - glyph.frame.minY) <= 0.5)
  }

  // MARK: Rule 6: the kept space can be double-clicked again

  @Test(arguments: [EmptyTextSample.boxes[2], EmptyTextSample.notes[1]])
  func `a double-click where an emptied, saved box's title or note was starts its edit`(
    emptied: Emptied,
  ) throws {
    let diagram = try EmptyTextSample.diagram()
    let before = TextSample.scene(of: diagram)
    var session = try EmptyTextSample.session(emptied, on: diagram, typing: nil)
    session.endTextEdit(.ended(text: ""), on: diagram)
    let saved = try diagram.applying(session.edits(on: diagram))
    let title = before.shapes.first { $0.id.rawValue == emptied.item }?.texts.first {
      $0.role == .title
    }
    let point = try title?.frame.center ?? EmptyTextSample.note(
      emptied.item,
      in: TextSample.scene(of: saved),
    )
    .frame.center
    var again = CanvasSession()

    again.doubleClick(at: point, of: saved)

    let edit = try #require(again.textEdit)
    #expect(edit.item.rawValue == emptied.item)
    #expect(edit.original.isEmpty)
  }

  // MARK: Rule 7: nothing else moves

  @Test(arguments: EmptyTextSample.everyKind)
  func `emptying a text on a placed diagram moves no other shape and no other note`(
    emptied: Emptied,
  ) throws {
    let before = try TextSample.scene(of: EmptyTextSample.diagram())
    let (scene, _) = try EmptyTextSample.editing(emptied)
    let saved = try emptied == EmptyTextSample.textShape ? scene : EmptyTextSample.saved(emptied)

    for after in [scene, saved] {
      #expect(EmptyTextSample.others(of: emptied.item, in: after) == EmptyTextSample.others(
        of: emptied.item,
        in: before,
      ))
    }
  }

  @Test(arguments: EmptyTextSample.arrangedItems)
  func `emptying a text on a diagram never dragged moves no other shape and no other note`(
    emptied: Emptied,
  ) throws {
    let diagram = try DragSample.arranged()
    let before = TextSample.scene(of: diagram)
    let (scene, _) = try EmptyTextSample.editing(emptied, in: diagram)
    let saved = try EmptyTextSample.saved(emptied, in: diagram)

    for after in [scene, saved] {
      #expect(EmptyTextSample.others(of: emptied.item, in: after) == EmptyTextSample.others(
        of: emptied.item,
        in: before,
      ))
    }
  }
}
