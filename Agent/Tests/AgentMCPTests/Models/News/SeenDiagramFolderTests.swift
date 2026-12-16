import CoreDiagram
import DiagramFiles
import Foundation
import Testing
@testable import AgentMCP

/// The seen copies on disk, in a temporary state folder, for one reader.
struct SeenDiagramFolderTests {
  private let state: TemporaryFolder
  private let store: SeenDiagramFolder
  private let shop = URL(fileURLWithPath: "/projects/shop-app/diagrams/shop.diagram")

  init() throws {
    state = try TemporaryFolder()
    store = SeenDiagramFolder(reader: "pid-123", root: state.url)
  }

  @Test
  func `a diagram marked seen is read back with its file and summary`() throws {
    let diagram = try shopDiagram()

    store.markSeen(diagram, in: shop, summary: "- renamed")

    #expect(store.seenDiagram(for: shop) == SeenDiagram(
      file: shop,
      diagram: diagram,
      summary: "- renamed",
    ))
  }

  @Test
  func `marking seen with no summary keeps the last summary told`() throws {
    let diagram = try shopDiagram()
    let later = try diagram.applying([.setTitle("Later")])

    store.markSeen(diagram, in: shop, summary: "- renamed")
    store.markSeen(later, in: shop, summary: nil)

    #expect(store.seenDiagram(for: shop)?.diagram == later)
    #expect(store.seenDiagram(for: shop)?.summary == "- renamed")
  }

  @Test
  func `the seen copy is a diagram file in the reader's own folder, outside the project`(
  ) throws {
    let diagram = try shopDiagram()

    store.markSeen(diagram, in: shop, summary: nil)

    let copy = state.url.appending(path: "readers/pid-123/shop-e5ccafcb.diagram")
    #expect(try DiagramFile.read(contentsOf: copy) == diagram)
  }

  @Test
  func `the same name in two projects keeps two seen copies`() throws {
    let other = URL(fileURLWithPath: "/projects/other/diagrams/shop.diagram")
    let diagram = try shopDiagram()
    let otherDiagram = try diagram.applying([.setTitle("Other")])

    store.markSeen(diagram, in: shop, summary: nil)
    store.markSeen(otherDiagram, in: other, summary: nil)

    #expect(store.seenDiagram(for: shop)?.diagram == diagram)
    #expect(store.seenDiagram(for: other)?.diagram == otherDiagram)
    #expect(store.seenFiles() == [other, shop])
  }

  @Test
  func `another reader sees none of this reader's copies`() throws {
    let otherReader = SeenDiagramFolder(reader: "pid-456", root: state.url)

    try store.markSeen(shopDiagram(), in: shop, summary: nil)

    #expect(otherReader.seenDiagram(for: shop) == nil)
    #expect(otherReader.seenFiles().isEmpty)
  }

  @Test
  func `a closed copy is kept but left out of the seen files, marked seen or not, until reopened`(
  ) throws {
    let other = URL(fileURLWithPath: "/projects/shop-app/diagrams/plan.diagram")
    let later = try shopDiagram().applying([.setTitle("Later")])
    try store.markSeen(shopDiagram(), in: shop, summary: nil)
    try store.markSeen(shopDiagram(), in: other, summary: nil)

    store.close(shop)
    store.markSeen(later, in: shop, summary: nil)
    let whileClosed = store.seenFiles()
    let closed = store.isClosed(shop)
    store.reopen(shop)

    #expect(whileClosed == [other])
    #expect(closed)
    #expect(store.seenDiagram(for: shop)?.diagram == later)
    #expect(!store.isClosed(shop))
    #expect(store.seenFiles() == [other, shop])
  }

  @Test
  func `closing a diagram never seen keeps nothing`() {
    store.close(shop)

    #expect(store.seenDiagram(for: shop) == nil)
    #expect(!store.isClosed(shop))
    #expect(store.seenFiles().isEmpty)
  }

  @Test
  func `a record kept without the closed flag reads as open`() throws {
    try store.markSeen(shopDiagram(), in: shop, summary: nil)
    let record = state.url.appending(path: "readers/pid-123/shop-e5ccafcb.json")
    try Data(#"{"file":"/projects/shop-app/diagrams/shop.diagram"}"#.utf8).write(to: record)

    #expect(!store.isClosed(shop))
    #expect(store.seenFiles() == [shop])
  }

  @Test
  func `forgetting all removes every seen copy, closed ones too`() throws {
    let other = URL(fileURLWithPath: "/projects/shop-app/diagrams/plan.diagram")
    try store.markSeen(shopDiagram(), in: shop, summary: nil)
    try store.markSeen(shopDiagram(), in: other, summary: nil)
    store.close(shop)

    store.forgetAll()

    #expect(store.seenDiagram(for: shop) == nil)
    #expect(store.seenDiagram(for: other) == nil)
    #expect(store.seenFiles().isEmpty)
  }

  @Test
  func `a diagram never marked has no seen copy`() {
    #expect(store.seenDiagram(for: shop) == nil)
  }

  @Test(arguments: [
    ("pid-123", "pid-123"),
    ("1f0e-session_2", "1f0e-session_2"),
    ("a/b", "reader-e620c319"),
    ("..", "reader-07da1a07"),
    ("", "reader-cbf29ce4"),
  ])
  func `a reader's folder name is its id when that is safe, else a hash of it`(
    reader: String,
    folder: String,
  ) {
    #expect(SeenDiagramFolder.folderName(for: reader) == folder)
  }

  @Test
  func `the key is the diagram's name and a short hash of its project, the same every time`() {
    #expect(SeenDiagramFolder.key(for: shop) == "shop-e5ccafcb")
  }

  @Test
  func `the state folder is CANVAS_STATE_DIR when set, else the user's caches folder`() {
    let set = SeenDiagramFolder.root(variables: ["CANVAS_STATE_DIR": "/tmp/state"])
    let unset = SeenDiagramFolder.root(variables: [:])

    #expect(set.path == "/tmp/state")
    #expect(unset.path.hasSuffix("Library/Caches/com.adammcarter.layout-design.canvas"))
  }
}
