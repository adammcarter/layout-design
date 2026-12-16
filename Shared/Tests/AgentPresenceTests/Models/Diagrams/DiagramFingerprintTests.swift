import Foundation
import Testing
@testable import AgentPresence

struct DiagramFingerprintTests {
  @Test
  func `one file always gives the same fingerprint, and two files two`() {
    let shop = URL(fileURLWithPath: "/projects/a/diagrams/shop.diagram")

    #expect(DiagramFingerprint(fileURL: shop) == DiagramFingerprint(fileURL: shop))
    #expect(DiagramFingerprint(fileURL: shop) != fingerprint("plan"))
  }

  @Test
  func `a fingerprint is 64 hex digits and holds nothing of the path`() {
    let digest = fingerprint("shop").hexDigest

    #expect(digest.count == 64)
    #expect(digest.allSatisfy { character in
      character.isHexDigit
    })
    #expect(!digest.contains("shop"))
  }

  @Test
  func `a dotted spelling and a symlinked folder give the file's own fingerprint`() throws {
    let folder = try PresenceFolder()
    let real = folder.url.appending(path: "real", directoryHint: .isDirectory)
    let link = folder.url.appending(path: "link")
    try FileManager.default.createDirectory(at: real, withIntermediateDirectories: true)
    try FileManager.default.createSymbolicLink(at: link, withDestinationURL: real)
    let file = real.appending(path: "shop.diagram")
    try Data("{}".utf8).write(to: file)

    let direct = DiagramFingerprint(fileURL: file)
    let dotted =
      DiagramFingerprint(fileURL: URL(fileURLWithPath: real.path + "/./x/../shop.diagram"))
    let linked = DiagramFingerprint(fileURL: link.appending(path: "shop.diagram"))

    #expect(dotted == direct)
    #expect(linked == direct)
  }

  @Test
  func `a file not made yet keeps its fingerprint once it is made, under a symlinked folder`(
  ) throws {
    let folder = try PresenceFolder()
    let real = folder.url.appending(path: "real", directoryHint: .isDirectory)
    let link = folder.url.appending(path: "link")
    try FileManager.default.createDirectory(at: real, withIntermediateDirectories: true)
    try FileManager.default.createSymbolicLink(at: link, withDestinationURL: real)
    let file = link.appending(path: "new.diagram")

    let before = DiagramFingerprint(fileURL: file)
    try Data("{}".utf8).write(to: file)
    let after = DiagramFingerprint(fileURL: file)

    #expect(before == after)
    #expect(after == DiagramFingerprint(fileURL: real.appending(path: "new.diagram")))
  }

  @Test(arguments: [
    "",
    "abc",
    String(repeating: "A", count: 64),
    String(repeating: "g", count: 64),
    String(repeating: "a", count: 65),
    "/Users/someone/diagrams/shop.diagram",
  ])
  func `decoding refuses anything but 64 lowercase hex digits`(text: String) throws {
    let json = try JSONEncoder().encode([text])

    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode([DiagramFingerprint].self, from: json)
    }
  }
}
