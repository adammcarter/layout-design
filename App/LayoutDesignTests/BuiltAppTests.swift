import AppUI
import Foundation
import Security
import Testing
import UniformTypeIdentifiers

/// Reads the built app without starting it: what it declares and what it may do.
struct BuiltAppTests {
  private static let appURL = Bundle(for: BundleMarker.self).bundleURL
    .deletingLastPathComponent()
    .appending(path: "LayoutDesign.app")

  private static func infoPlist() throws -> [String: Any] {
    let data = try Data(contentsOf: appURL.appending(path: "Contents/Info.plist"))
    let plist = try PropertyListSerialization.propertyList(from: data, format: nil)

    return try #require(plist as? [String: Any])
  }

  static func entitlements(of bundle: URL = appURL) throws -> [String: Any] {
    var code: SecStaticCode?
    #expect(SecStaticCodeCreateWithPath(bundle as CFURL, [], &code) == errSecSuccess)
    var information: CFDictionary?
    let flags = SecCSFlags(rawValue: kSecCSRequirementInformation)
    #expect(try SecCodeCopySigningInformation(#require(code), flags, &information) == errSecSuccess)
    let signing = try #require(information as? [String: Any])

    return try #require(signing[kSecCodeInfoEntitlementsDict as String] as? [String: Any])
  }

  @Test
  func `the app has its identifier`() throws {
    #expect(try Self.infoPlist()["CFBundleIdentifier"] as? String == "com.adammcarter.LayoutDesign")
  }

  @Test
  func `the app declares the file type the code opens, as JSON`() throws {
    let declarations = try #require(
      Self.infoPlist()["UTExportedTypeDeclarations"] as? [[String: Any]],
    )
    let declaration = try #require(declarations.first)
    let tags = try #require(declaration["UTTypeTagSpecification"] as? [String: Any])

    #expect(declarations.count == 1)
    #expect(declaration["UTTypeIdentifier"] as? String == UTType.layoutDesignDiagram.identifier)
    #expect(declaration["UTTypeConformsTo"] as? [String] == ["public.json"])
    #expect(tags["public.filename-extension"] as? [String] == ["diagram"])
  }

  @Test
  func `the app opens that file type as an editor`() throws {
    let types = try #require(Self.infoPlist()["CFBundleDocumentTypes"] as? [[String: Any]])
    let type = try #require(types.first)

    #expect(types.count == 1)
    #expect(type["LSItemContentTypes"] as? [String] == [UTType.layoutDesignDiagram.identifier])
    #expect(type["CFBundleTypeRole"] as? String == "Editor")
  }

  @Test
  func `the canvas built beside the app reports the app's version`() throws {
    let canvas = Self.appURL.deletingLastPathComponent().appending(path: "canvas")
    try #require(FileManager.default.isExecutableFile(atPath: canvas.path))
    let process = Process()
    let output = Pipe()
    process.executableURL = canvas
    process.arguments = ["--version"]
    process.standardOutput = output
    process.standardError = FileHandle.nullDevice

    try process.run()
    let printed = try output.fileHandleForReading.readToEnd() ?? Data()
    process.waitUntilExit()

    let version = String(bytes: printed, encoding: .utf8)?
      .trimmingCharacters(in: .whitespacesAndNewlines)
    let appVersion = try Self.infoPlist()["CFBundleShortVersionString"] as? String
    #expect(version == appVersion)
  }

  @Test
  func `the app is sandboxed and may read and write the files a person picks`() throws {
    let entitlements = try Self.entitlements()

    #expect(entitlements["com.apple.security.app-sandbox"] as? Bool == true)
    #expect(entitlements["com.apple.security.files.user-selected.read-write"] as? Bool == true)
    #expect(entitlements["com.apple.security.files.user-selected.read-only"] == nil)
  }
}

/// The Quick Look extensions inside the built app, read from the outside.
struct BuiltQuickLookTests {
  private static let plugIns = Bundle(for: BundleMarker.self).bundleURL
    .deletingLastPathComponent()
    .appending(path: "LayoutDesign.app/Contents/PlugIns")

  private static func extensionAttributes(of name: String) throws -> [String: Any] {
    let url = plugIns.appending(path: "\(name).appex/Contents/Info.plist")
    let plist = try PropertyListSerialization.propertyList(
      from: Data(contentsOf: url),
      format: nil,
    )
    let info = try #require(plist as? [String: Any])

    return try #require(info["NSExtension"] as? [String: Any])
  }

  @Test
  func `the app holds the preview and the thumbnail extensions and nothing else`() throws {
    let names = try FileManager.default.contentsOfDirectory(atPath: Self.plugIns.path).sorted()

    #expect(names == ["QuickLookPreview.appex", "QuickLookThumbnail.appex"])
  }

  @Test(arguments: [
    ("QuickLookPreview", "com.apple.quicklook.preview", "QuickLookPreview.PreviewProvider"),
    ("QuickLookThumbnail", "com.apple.quicklook.thumbnail", "QuickLookThumbnail.ThumbnailProvider"),
  ])
  func `each extension serves the diagram type from its provider`(
    name: String,
    point: String,
    principal: String,
  ) throws {
    let nsExtension = try Self.extensionAttributes(of: name)
    let attributes = try #require(nsExtension["NSExtensionAttributes"] as? [String: Any])

    #expect(nsExtension["NSExtensionPointIdentifier"] as? String == point)
    #expect(nsExtension["NSExtensionPrincipalClass"] as? String == principal)
    #expect(
      attributes["QLSupportedContentTypes"] as? [String] == [UTType.layoutDesignDiagram.identifier],
    )
  }

  @Test
  func `the preview is data-based`() throws {
    let nsExtension = try Self.extensionAttributes(of: "QuickLookPreview")
    let attributes = try #require(nsExtension["NSExtensionAttributes"] as? [String: Any])

    #expect(attributes["QLIsDataBasedPreview"] as? Bool == true)
  }

  @Test(arguments: ["QuickLookPreview", "QuickLookThumbnail"])
  func `each extension is sandboxed and may only read`(name: String) throws {
    let entitlements = try BuiltAppTests.entitlements(
      of: Self.plugIns.appending(path: "\(name).appex"),
    )

    #expect(entitlements["com.apple.security.app-sandbox"] as? Bool == true)
    #expect(entitlements["com.apple.security.files.user-selected.read-only"] as? Bool == true)
    #expect(entitlements["com.apple.security.files.user-selected.read-write"] == nil)
    #expect(entitlements["com.apple.security.network.client"] == nil)
  }
}

/// A class in the test bundle, used only to find where the bundle was built.
private final class BundleMarker {}
