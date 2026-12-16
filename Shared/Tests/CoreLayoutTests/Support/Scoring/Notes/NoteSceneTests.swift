import CoreGeometry
import Testing

struct NoteSceneTests {
  @Test
  func `a plain sample's walls are its boxes and labels, its lines its routes`() throws {
    let sample = LayoutSample.chain
    let scene = try #require(
      NoteScene(sample: sample, pins: [.box(1, height: 62)], frames: sample.todayDown),
    )

    #expect(scene.walls.count == 7)
    #expect(Array(scene.walls.prefix(5)) == sample.todayDown)
    #expect(scene.walls.dropFirst(5).map(\.size) == [
      Size(width: 42, height: 22),
      Size(width: 42, height: 22),
    ])
    #expect(scene.lines.count == 4)
    #expect(scene.borders.isEmpty)
    #expect(scene.notes == [
      NoteAnchor(item: .box(1), frame: sample.todayDown[1], size: Size(width: 220, height: 62)),
    ])
  }

  @Test
  func `a note on a link is anchored on its label, or on no size where it has none`() throws {
    let sample = LayoutSample.chain
    let scene = try #require(
      NoteScene(
        sample: sample,
        pins: [.link(0, height: 44), .link(1, height: 44)],
        frames: sample.todayDown,
      ),
    )
    let labelled = try #require(scene.notes.first?.frame)
    let bare = try #require(scene.notes.last?.frame)

    #expect(labelled.size == Size(width: 42, height: 22))
    #expect(scene.walls.contains(labelled))
    #expect(labelled.center.y > sample.todayDown[0].maxY)
    #expect(labelled.center.y < sample.todayDown[1].minY)
    #expect(bare.size == .zero)
    #expect(bare.minY >= sample.todayDown[1].maxY)
    #expect(bare.minY <= sample.todayDown[2].minY)
  }

  @Test
  func `a group is a border with a title for a wall, and a note on it anchors on its frame`(
  ) throws {
    let sample = GroupedSample.oneGroup
    let group = sample.todayDown[1]
    let scene = try #require(
      NoteScene(sample: sample, pins: [.box(1, height: 44)], frames: sample.todayDown),
    )

    #expect(scene.borders == [group])
    #expect(scene.walls.count == 6 + 4 + 1)
    #expect(!scene.walls.contains(group))
    #expect(scene.walls.last == Rect(x: group.minX + 12, y: group.minY + 8, width: 120, height: 24))
    #expect(scene.notes.first?.frame == group)
  }

  @Test(arguments: [
    (Rect(x: 0, y: 0, width: 300, height: 200), Rect(x: 12, y: 8, width: 120, height: 24)),
    (Rect(x: 0, y: 0, width: 100, height: 20), Rect(x: 12, y: 8, width: 88, height: 12)),
    (Rect(x: 0, y: 0, width: 10, height: 5), Rect(x: 12, y: 8, width: 0, height: 0)),
  ])
  func `a group's title is cut to its frame`(
    frame: Rect,
    title: Rect,
  ) {
    #expect(NoteScene.title(of: frame) == title)
  }

  @Test(arguments: [NoteItem.box(5), .box(-1), .link(4)])
  func `a note on an item the sample lacks makes no scene`(item: NoteItem) {
    let sample = LayoutSample.chain
    let pin = NotePin(item: item, size: Size(width: 220, height: 44))

    #expect(NoteScene(sample: sample, pins: [pin], frames: sample.todayDown) == nil)
  }
}
