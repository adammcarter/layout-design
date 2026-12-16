import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// Where agents' flags go: the outline round each item, the tab on the topmost, then leftmost,
/// item, both the same size on screen at any zoom, two agents on one item kept apart, and the
/// change ring hidden under a flag.
struct FlagLayoutTests {
  /// What a flag on one item, 200 by 80 at (100, 100), comes to at a zoom.
  struct Expected: Sendable, CustomTestStringConvertible {
    let zoom: Double
    let outline: CGRect
    let width: Double
    let tab: CGRect

    var testDescription: String {
      "zoom \(zoom)"
    }
  }

  private static func id(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  private static func flag(
    _ agent: String = "agent-1",
    color: AgentFlag.Color = .purple,
    on items: [String],
  ) throws -> AgentFlag {
    try AgentFlag(
      agent: agent,
      name: agent,
      color: color,
      items: Set(items.map(id)),
    )
  }

  /// Every name 60 points wide on screen.
  private static func sixty(_: String) -> Double {
    60
  }

  @Test(arguments: [
    Expected(
      zoom: 1,
      outline: CGRect(x: 93.75, y: 93.75, width: 212.5, height: 92.5),
      width: 1.5,
      tab: CGRect(x: 93, y: 76.5, width: 72, height: 18),
    ),
    Expected(
      zoom: 2,
      outline: CGRect(x: 96.875, y: 96.875, width: 206.25, height: 86.25),
      width: 0.75,
      tab: CGRect(x: 96.5, y: 88.25, width: 36, height: 9),
    ),
    Expected(
      zoom: 0.5,
      outline: CGRect(x: 87.5, y: 87.5, width: 225, height: 105),
      width: 3,
      tab: CGRect(x: 86, y: 60, width: 144, height: 36),
    ),
  ])
  func `the outline hugs the item and the tab sits on its top-left, the same size on screen`(
    expected: Expected,
  ) throws {
    let scene = try SceneSample.scene([
      SceneSample.shape("box", frame: Rect(x: 100, y: 100, width: 200, height: 80)),
    ])

    let layout = try FlagLayout(
      flags: [Self.flag(on: ["box"])],
      scene: scene,
      zoom: expected.zoom,
      nameWidth: Self.sixty,
    )

    let outline = try #require(layout.outlines.first)
    let tab = try #require(layout.tabs.first)
    #expect(layout.outlines.count == 1)
    #expect(outline.ring.frame == expected.outline)
    #expect(outline.ring.width == expected.width)
    #expect(outline.color == .purple)
    #expect(try outline.item == Self.id("box"))
    #expect(outline.agent == "agent-1")
    #expect(tab.frame == expected.tab)
    #expect(tab.name == "agent-1")
    #expect(tab.agent == "agent-1")
    #expect(try tab.item == Self.id("box"))
  }

  @Test(arguments: [
    (["a", "b", "c"], "c"),
    (["a", "b"], "b"),
    (["a"], "a"),
  ])
  func `one tab to a flag, on its topmost, then leftmost, item`(
    items: [String],
    bearer: String,
  ) throws {
    let frames = [
      "a": Rect(x: 0, y: 100, width: 50, height: 40),
      "b": Rect(x: 200, y: 50, width: 50, height: 40),
      "c": Rect(x: 100, y: 50, width: 50, height: 40),
    ]
    let scene = try SceneSample.scene(items.map { name in
      try SceneSample.shape(name, frame: frames[name] ?? Rect(x: 0, y: 0, width: 0, height: 0))
    })

    let layout = try FlagLayout(
      flags: [Self.flag(on: items)],
      scene: scene,
      zoom: 1,
      nameWidth: Self.sixty,
    )

    let tab = try #require(layout.tabs.first)
    let frame = try #require(frames[bearer])
    #expect(layout.tabs.count == 1)
    #expect(layout.outlines.count == items.count)
    #expect(tab.frame.minX < frame.minX)
    #expect(tab.frame.maxY <= frame.minY)
    #expect(tab.frame.maxY > frame.minY - 10)
  }

  @Test(arguments: [0.5, 1.0, 2.0])
  func `two agents on one item keep both outlines and both tabs apart`(zoom: Double) throws {
    let scene = try SceneSample.scene([
      SceneSample.shape("box", frame: Rect(x: 100, y: 100, width: 200, height: 80)),
    ])

    let layout = try FlagLayout(
      flags: [
        Self.flag("first", on: ["box"]),
        Self.flag("second", color: .orange, on: ["box"]),
      ],
      scene: scene,
      zoom: zoom,
      nameWidth: Self.sixty,
    )

    let inner = try #require(layout.outlines.first)
    let outer = try #require(layout.outlines.last)
    let tabs = layout.tabs
    #expect(layout.outlines.count == 2)
    #expect(outer.color == .orange)
    let outerRing = outer.ring
    let innerRing = inner.ring
    #expect(outerRing.frame.minX + outerRing.width / 2 < innerRing.frame.minX - innerRing.width / 2)
    #expect(outerRing.frame.minY + outerRing.width / 2 < innerRing.frame.minY - innerRing.width / 2)
    #expect(tabs.count == 2)
    #expect(tabs.map(\.name) == ["first", "second"])
    #expect(!tabs[0].frame.intersects(tabs[1].frame))
    #expect(tabs[0].frame.minY == tabs[1].frame.minY)
    #expect(abs(tabs[1].frame.minX - tabs[0].frame.maxX - FlagLayout.tabSpacing / zoom) < 1e-9)
  }

  @Test
  func `two agents' tabs on one item sit in a row on the outer line`() throws {
    let scene = try SceneSample.scene([
      SceneSample.shape("box", frame: Rect(x: 100, y: 100, width: 200, height: 80)),
    ])

    let layout = try FlagLayout(
      flags: [
        Self.flag("first", on: ["box"]),
        Self.flag("second", color: .orange, on: ["box"]),
      ],
      scene: scene,
      zoom: 1,
      nameWidth: Self.sixty,
    )

    #expect(layout.tabs.map(\.frame) == [
      CGRect(x: 89.5, y: 73, width: 72, height: 18),
      CGRect(x: 165.5, y: 73, width: 72, height: 18),
    ])
  }

  @Test(arguments: [
    (ShapeForm.rectangle, 0.5),
    (.rectangle, 1),
    (.ellipse, 2),
    (.diamond, 1),
  ])
  func `a flag's line is the change ring's own line`(
    form: ShapeForm,
    zoom: Double,
  ) throws {
    let frame = Rect(x: 100, y: 100, width: 200, height: 80)
    let scene = try SceneSample.scene([SceneSample.shape("box", form: form, frame: frame)])

    let layout = try FlagLayout(
      flags: [Self.flag(on: ["box"])],
      scene: scene,
      zoom: zoom,
      nameWidth: Self.sixty,
    )

    let ring = ScenePainter.ringGeometry(
      form: form,
      frame: frame.cgRect,
      cornerRadius: 0,
      zoom: zoom,
    )
    #expect(layout.outlines.map(\.ring) == [ring])
  }

  @Test
  func `a tab near the right edge stays inside the canvas area`() throws {
    let scene = try SceneSample.scene([
      SceneSample.shape("left", frame: Rect(x: 0, y: 0, width: 40, height: 20)),
      SceneSample.shape("right", frame: Rect(x: 300, y: 0, width: 40, height: 20)),
    ])

    let layout = try FlagLayout(
      flags: [Self.flag(on: ["right"])],
      scene: scene,
      zoom: 1,
    ) { _ in
      100
    }

    let tab = try #require(layout.tabs.first)
    #expect(tab.frame.maxX == CanvasArea.rect(around: scene).maxX)
  }

  @Test
  func `a change ring with an owner becomes that owner's mark and the rest stay grey`() throws {
    let owner = ChangeOwner(agent: "agent-1", name: "Claude Code", color: .orange)
    let other = ChangeOwner(agent: "agent-2", name: "Claude Code 2", color: .pink)

    let marks = try FlagLayout.ringMarks(
      rings: [Self.id("a"): 1, Self.id("b"): 0.5, Self.id("c"): 0.3, Self.id("d"): 0],
      owners: [Self.id("a"): owner, Self.id("b"): owner, Self.id("d"): other],
    )

    #expect(try marks.grey == [Self.id("c"): 0.3])
    #expect(try marks.flags == [
      AgentFlag(
        agent: "agent-1",
        name: "Claude Code",
        color: .orange,
        items: [Self.id("a"), Self.id("b")],
      ),
    ])
  }

  @Test
  func `an item the scene does not hold has no flag`() throws {
    let scene = try SceneSample.scene([
      SceneSample.shape("box", frame: Rect(x: 100, y: 100, width: 200, height: 80)),
    ])

    let layout = try FlagLayout(
      flags: [Self.flag(on: ["gone"])],
      scene: scene,
      zoom: 1,
      nameWidth: Self.sixty,
    )

    #expect(layout.outlines.isEmpty)
    #expect(layout.tabs.isEmpty)
    #expect(layout.flagged.isEmpty)
  }

  @Test
  func `the change ring is hidden on an item a flag is on and kept on others`() throws {
    let scene = try SceneSample.scene([
      SceneSample.shape("a", frame: Rect(x: 0, y: 0, width: 50, height: 40)),
      SceneSample.shape("b", frame: Rect(x: 100, y: 0, width: 50, height: 40)),
    ])
    let layout = try FlagLayout(
      flags: [Self.flag(on: ["a"])],
      scene: scene,
      zoom: 1,
      nameWidth: Self.sixty,
    )

    let rings = try layout.hidingRings([Self.id("a"): 1, Self.id("b"): 0.5])

    #expect(try rings == [Self.id("b"): 0.5])
  }
}
