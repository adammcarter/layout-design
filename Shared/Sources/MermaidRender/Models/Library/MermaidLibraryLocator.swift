import Foundation

/// Looks for the resource bundle by hand, in the places a program or app keeps it. SwiftPM's
/// generated `Bundle.module` would trap when the bundle is missing, so it is never used.
struct MermaidLibraryLocator: MermaidLibraryLocating {
  static let bundleName = "Shared_MermaidRender.bundle"

  /// In the app's resources, beside the program with its links resolved, in the resources of
  /// the app a helper program sits in, and beside the binary that holds this code. Never the
  /// working directory.
  static var standardPlaces: [URL] {
    let main = Bundle.main
    let code = Bundle(for: MermaidBundleAnchor.self)
    return places(
      appResources: main.bundleURL.pathExtension == "app" ? main.resourceURL : nil,
      executable: main.executableURL,
      codeBinary: code.bundleURL,
    )
  }

  /// The app's resources, the folder of the program once its links are resolved (never the
  /// folder it was started from, which a link can put anywhere), the app's resources when that
  /// folder is an app's `Contents/Helpers`, and the folder beside the binary that holds this
  /// code, which is where a test run finds the bundle.
  static func places(
    appResources: URL?,
    executable: URL?,
    codeBinary: URL,
  ) -> [URL] {
    let programFolder = executable?.resolvingSymlinksInPath().deletingLastPathComponent()
    let candidates: [URL?] = [
      appResources,
      programFolder,
      programFolder.flatMap(helperAppResources),
      codeBinary.deletingLastPathComponent(),
    ]
    var places: [URL] = []
    for case let place? in candidates where !places.contains(place) {
      places.append(place)
    }
    return places
  }

  /// `Contents/Resources` for a program folder that is an app's `Contents/Helpers`, else nil,
  /// so a program outside an app never looks in a folder beside its own.
  private static func helperAppResources(_ programFolder: URL) -> URL? {
    let contents = programFolder.deletingLastPathComponent()
    guard
      programFolder.lastPathComponent == "Helpers",
      contents.lastPathComponent == "Contents"
    else {
      return nil
    }
    return contents.appending(path: "Resources", directoryHint: .isDirectory)
  }

  private static let folders = ["Contents/Resources/Mermaid", "Mermaid"]

  private let searchPlaces: [URL]

  init(searchPlaces: [URL]) {
    self.searchPlaces = searchPlaces
  }

  func loadResources() throws(MermaidRenderError) -> MermaidResources {
    for place in searchPlaces {
      let bundle = place.appending(path: Self.bundleName, directoryHint: .isDirectory)
      for folder in Self.folders {
        if let resources = Self.resources(in: bundle.appending(path: folder)) {
          return resources
        }
      }
    }
    throw .libraryMissing
  }

  private static func resources(in folder: URL) -> MermaidResources? {
    guard
      let library = try? String(
        contentsOf: folder.appending(path: "mermaid.min.js"),
        encoding: .utf8,
      ),
      let bridge = try? String(
        contentsOf: folder.appending(path: "MermaidBridge.js"),
        encoding: .utf8,
      )
    else {
      return nil
    }
    return MermaidResources(library: library, bridge: bridge)
  }
}
