/// The two locks that keep the page from fetching anything. Each is enough alone; tests switch
/// them off one at a time to prove it.
struct MermaidLocks: OptionSet {
  /// The page's Content-Security-Policy: no loads of any kind, inline styles only.
  static let contentSecurityPolicy = MermaidLocks(rawValue: 1 << 0)
  /// Outside the page: a content rule list that blocks every load, and a navigation
  /// delegate that refuses every navigation after the page's own first load.
  static let blockedLoads = MermaidLocks(rawValue: 1 << 1)
  static let all: MermaidLocks = [.contentSecurityPolicy, .blockedLoads]

  let rawValue: Int
}
