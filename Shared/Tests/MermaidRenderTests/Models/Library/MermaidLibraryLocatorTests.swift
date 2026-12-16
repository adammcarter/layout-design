import Foundation
import Testing
@testable import MermaidRender

struct MermaidLibraryLocatorTests {
  @Test(arguments: ["Contents/Resources/Mermaid", "Mermaid"])
  func `finds the library in a bundle beside the program`(layout: String) throws {
    let place = try TemporaryFolder.make()
    defer {
      try? FileManager.default.removeItem(at: place)
    }
    let folder = place.appending(path: "Shared_MermaidRender.bundle/\(layout)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try Data("var mermaid = {};".utf8).write(to: folder.appending(path: "mermaid.min.js"))
    try Data("var bridge = {};".utf8).write(to: folder.appending(path: "MermaidBridge.js"))

    let resources = try MermaidLibraryLocator(searchPlaces: [place]).loadResources()

    #expect(resources.library == "var mermaid = {};")
    #expect(resources.bridge == "var bridge = {};")
  }

  @Test
  func `a bundle without the library counts as missing`() throws {
    let place = try TemporaryFolder.make()
    defer {
      try? FileManager.default.removeItem(at: place)
    }
    let folder = place.appending(path: "Shared_MermaidRender.bundle/Mermaid")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try Data("var bridge = {};".utf8).write(to: folder.appending(path: "MermaidBridge.js"))

    #expect(throws: MermaidRenderError.libraryMissing) {
      try MermaidLibraryLocator(searchPlaces: [place]).loadResources()
    }
  }

  @Test
  func `a program started through a link finds the bundle beside the real program`() throws {
    let place = try TemporaryFolder.make()
    defer {
      try? FileManager.default.removeItem(at: place)
    }
    let real = place.appending(path: "real", directoryHint: .isDirectory)
    let started = place.appending(path: "started", directoryHint: .isDirectory)
    try Self.plantBundle(in: real, library: "var real = {};")
    try Self.plantBundle(in: started, library: "var lookAlike = {};")
    try Data().write(to: real.appending(path: "canvas"))
    try FileManager.default.createSymbolicLink(
      at: started.appending(path: "canvas"),
      withDestinationURL: real.appending(path: "canvas"),
    )

    let places = MermaidLibraryLocator.places(
      appResources: nil,
      executable: started.appending(path: "canvas"),
      codeBinary: place.appending(path: "elsewhere/Code.xctest"),
    )
    let resources = try MermaidLibraryLocator(searchPlaces: places).loadResources()

    #expect(resources.library == "var real = {};")
  }

  @Test
  func `a helper inside an app finds the bundle in the app's own resources`() throws {
    let place = try TemporaryFolder.make()
    defer {
      try? FileManager.default.removeItem(at: place)
    }
    let contents = place.appending(path: "Some.app/Contents", directoryHint: .isDirectory)
    let helpers = contents.appending(path: "Helpers", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: helpers, withIntermediateDirectories: true)
    try Data().write(to: helpers.appending(path: "canvas"))
    try Self.plantBundle(in: contents.appending(path: "Resources"), library: "var app = {};")

    let places = MermaidLibraryLocator.places(
      appResources: nil,
      executable: helpers.appending(path: "canvas"),
      codeBinary: place.appending(path: "elsewhere/Code.xctest"),
    )
    let resources = try MermaidLibraryLocator(searchPlaces: places).loadResources()

    #expect(resources.library == "var app = {};")
  }

  @Test
  func `a helper looks beside itself, then in the app's resources, then beside the code`() {
    let contents = URL(filePath: "/Apps/Some.app/Contents", directoryHint: .isDirectory)

    let places = MermaidLibraryLocator.places(
      appResources: nil,
      executable: contents.appending(path: "Helpers/canvas"),
      codeBinary: URL(filePath: "/elsewhere/Code.xctest"),
    )

    #expect(places.map(\.path) == [
      "/Apps/Some.app/Contents/Helpers",
      "/Apps/Some.app/Contents/Resources",
      "/elsewhere",
    ])
  }

  @Test
  func `a program outside an app never looks in a Resources folder beside its own`() {
    let places = MermaidLibraryLocator.places(
      appResources: nil,
      executable: URL(filePath: "/plugin/libexec/canvas"),
      codeBinary: URL(filePath: "/elsewhere/Code.xctest"),
    )

    #expect(places.map(\.path) == ["/plugin/libexec", "/elsewhere"])
  }

  @Test
  func `a look-alike bundle in the working directory is never loaded`() throws {
    let workingDirectory = URL(
      filePath: FileManager.default.currentDirectoryPath,
      directoryHint: .isDirectory,
    )
    let planted = workingDirectory.appending(path: MermaidLibraryLocator.bundleName)
    try #require(!FileManager.default.fileExists(atPath: planted.path))
    try Self.plantBundle(in: workingDirectory, library: "var lookAlike = {};")
    defer {
      try? FileManager.default.removeItem(at: planted)
    }

    let resources = try MermaidLibraryLocator(
      searchPlaces: MermaidLibraryLocator.standardPlaces,
    ).loadResources()

    #expect(resources.library != "var lookAlike = {};")
    #expect(resources.library.utf8.count > 5_000_000)
  }

  @Test
  func `the standard places find the bundle this build ships`() throws {
    let resources = try MermaidLibraryLocator(
      searchPlaces: MermaidLibraryLocator.standardPlaces,
    ).loadResources()

    #expect(resources.library.utf8.count > 5_000_000)
  }

  private static func plantBundle(
    in place: URL,
    library: String,
  ) throws {
    let folder = place.appending(path: "\(MermaidLibraryLocator.bundleName)/Mermaid")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try Data(library.utf8).write(to: folder.appending(path: "mermaid.min.js"))
    try Data("var bridge = {};".utf8).write(to: folder.appending(path: "MermaidBridge.js"))
  }
}
