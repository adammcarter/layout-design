import Foundation
import WebKit

/// The content rule list that blocks every load, compiled once per process.
@MainActor
enum MermaidLoadBlocker {
  private static let rules = """
  [{"trigger": {"url-filter": ".*"}, "action": {"type": "block"}}]
  """

  private static var compiled: WKContentRuleList?

  static func ruleList() async throws(MermaidRenderError) -> WKContentRuleList {
    if let compiled {
      return compiled
    }

    let folder = FileManager.default.temporaryDirectory
      .appending(path: "MermaidRender", directoryHint: .isDirectory)
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    guard let store = WKContentRuleListStore(url: folder) else {
      throw .webViewFailed(reason: "The rule list store could not be opened.")
    }

    let list: WKContentRuleList?
    do {
      list = try await store.compileContentRuleList(
        forIdentifier: "MermaidRenderBlocksEveryLoad",
        encodedContentRuleList: rules,
      )
    } catch {
      throw .webViewFailed(reason: error.localizedDescription)
    }
    guard let list else {
      throw .webViewFailed(reason: "The rule list did not compile.")
    }

    compiled = list
    return list
  }
}
