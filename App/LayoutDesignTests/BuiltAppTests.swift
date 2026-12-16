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

  private static func entitlements() throws -> [String: Any] {
    var code: SecStaticCode?
    #expect(SecStaticCodeCreateWithPath(appURL as CFURL, [], &code) == errSecSuccess)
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

/// A class in the test bundle, used only to find where the bundle was built.
private final class BundleMarker {}
