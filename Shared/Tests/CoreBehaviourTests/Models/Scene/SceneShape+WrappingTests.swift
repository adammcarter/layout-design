import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A title wider than the wrap width and the lines a box draws it on.
struct WrappedTitle: Sendable, CustomTestStringConvertible {
  let testDescription: String
  let title: String
  let lines: [String]
}

struct SceneShapeWrappingTests {
  /// The widest a title is drawn on one line before it wraps: 19 characters fit, 20 do not.
  private static let wrapWidth = 136.0
  private static let family = "👩‍👩‍👧‍👦"
  private static let ellipsis = "…"
  /// Six words that need two lines: "alpha beta gamma" and "delta epsilon zeta".
  private static let twoLines = "alpha beta gamma delta epsilon zeta"

  static let oneLineTitles = ["abc", Sample.text(count: 19), "alpha beta gamma", ""]

  @Test(arguments: oneLineTitles)
  func `a title no wider than the wrap width stays on one line`(title: String) throws {
    let shape = try Sample.shape("a", title: title, at: .zero)

    let titles = try Sample.sceneShape(shape).texts.filter { $0.role == .title }

    #expect(titles.map(\.text) == (title.isEmpty ? [] : [title]))
  }

  static let wrappedTitles: [WrappedTitle] = [
    WrappedTitle(
      testDescription: "words break between words",
      title: twoLines,
      lines: ["alpha beta gamma", "delta epsilon zeta"],
    ),
    WrappedTitle(
      testDescription: "one word wider than the wrap width breaks inside the word",
      title: Sample.text(count: 20),
      lines: [Sample.text(count: 19), "a"],
    ),
    WrappedTitle(
      testDescription: "words left over after two lines end the second with an ellipsis",
      title: twoLines + " eta theta",
      lines: ["alpha beta gamma", "delta epsilon zeta" + ellipsis],
    ),
    WrappedTitle(
      testDescription: "one very long word ends the second line with an ellipsis",
      title: Sample.text(count: 40),
      lines: [Sample.text(count: 19), Sample.text(count: 18) + ellipsis],
    ),
    WrappedTitle(
      testDescription: "an emoji made of several code points is never split",
      title: String(repeating: family, count: 20),
      lines: [String(repeating: family, count: 19), family],
    ),
    WrappedTitle(
      testDescription: "CJK text with no spaces breaks between characters",
      title: String(repeating: "漢", count: 25),
      lines: [String(repeating: "漢", count: 19), String(repeating: "漢", count: 6)],
    ),
  ]

  @Test(arguments: wrappedTitles)
  func `a title wider than the wrap width is drawn on two lines, each as wide as its text`(
    wrapped: WrappedTitle,
  ) throws {
    let shape = try Sample.shape("a", title: wrapped.title, at: .zero)

    let titles = try Sample.sceneShape(shape).texts.filter { $0.role == .title }

    #expect(titles.map(\.text) == wrapped.lines)
    #expect(titles.map(\.frame.size.width) == wrapped.lines.map { line in
      Double(line.count) * FixedWidthMeasurer.characterWidth
    })
    #expect(titles.allSatisfy { $0.frame.size.width <= Self.wrapWidth })
  }

  @Test(arguments: [ShapeForm.rectangle, .ellipse, .diamond])
  func `a wrapped title's lines stack one under the other, centred in the box`(
    form: ShapeForm,
  ) throws {
    let shape = try Sample.shape("a", form: form, title: Self.twoLines, at: .zero)

    let scene = try Sample.sceneShape(shape)

    let titles = scene.texts.filter { $0.role == .title }
    try #require(titles.count == 2)
    let areAllCentered = titles.allSatisfy(\.isCentered)
    #expect(areAllCentered)
    #expect(titles.allSatisfy { $0.frame.center.x == scene.frame.center.x })
    #expect(titles[0].frame.maxY <= titles[1].frame.minY)
    #expect((titles[0].frame.minY + titles[1].frame.maxY) / 2 == scene.frame.center.y)
    #expect(Self.holds(scene.frame, titles))
  }

  @Test
  func `a subtitle sits under both lines of a wrapped title, the three centred together`() throws {
    let shape = try Sample.shape("a", title: Self.twoLines, subtitle: "de", at: .zero)

    let scene = try Sample.sceneShape(shape)

    try #require(scene.texts.map(\.role) == [.title, .title, .subtitle])
    let texts = scene.texts
    #expect(texts[2].text == "de")
    #expect(texts[0].frame.maxY <= texts[1].frame.minY)
    #expect(texts[1].frame.maxY <= texts[2].frame.minY)
    #expect((texts[0].frame.minY + texts[2].frame.maxY) / 2 == scene.frame.center.y)
    #expect(Self.holds(scene.frame, texts))
  }

  @Test
  func `after an icon, a wrapped title's lines start where its text starts, left-aligned`(
  ) throws {
    let shape = try Sample.shape("a", title: Self.twoLines, icon: .cloud, at: .zero)

    let scene = try Sample.sceneShape(shape)

    let icon = try #require(scene.icon)
    let titles = scene.texts.filter { $0.role == .title }
    #expect(titles.count == 2)
    #expect(titles.allSatisfy { !$0.isCentered })
    #expect(titles.allSatisfy { $0.frame.minX == icon.frame.maxX + 10 })
    #expect(Self.holds(scene.frame, titles))
  }

  @Test
  func `a box with a stored size keeps one title line, cut to its room`() throws {
    let shape = try Sample.shape(
      "a",
      title: Self.twoLines,
      at: .zero,
      size: Size(width: 200, height: 60),
    )

    let scene = try Sample.sceneShape(shape)

    #expect(scene.frame.size == Size(width: 200, height: 60))
    #expect(scene.texts.map(\.text) == [Self.twoLines])
    #expect(scene.texts.first?.frame == Rect(x: 12, y: 22, width: 176, height: 16))
  }

  /// Whether the box holds every text's frame, edges included.
  private static func holds(
    _ box: Rect,
    _ texts: [SceneText],
  ) -> Bool {
    texts.map(\.frame).allSatisfy { inner in
      inner.minX >= box.minX && inner.maxX <= box.maxX
        && inner.minY >= box.minY && inner.maxY <= box.maxY
    }
  }
}
