/// How a `MermaidRenderer` runs. Production uses the defaults; tests change them.
struct MermaidRendererSettings {
  /// Renders one web view does before it is replaced. Its content process grows by about
  /// 10 MB per large render, so 20 keeps it near 300 MB while a page start (about 1.5 s)
  /// costs at most one render in twenty.
  var rendersPerWebView = 20
  /// How long one render may take, a cold page start included.
  var deadline: Duration = .seconds(15)
  /// Which locks against fetching are on.
  var locks: MermaidLocks = .all
  /// Mermaid's own text limit, which draws an error picture when passed.
  var mermaidTextLimit = 50000
  /// The widest or tallest picture accepted, checked before the web view is made that size.
  var maximumPictureSide = MermaidRenderer.maximumPictureSide
  /// The largest PDF accepted, in bytes.
  var maximumPDFBytes = MermaidRenderer.maximumPDFBytes
  /// Renders within `timeOutWindow` that leave a page busy before drawing pauses.
  var timeOutsBeforePause = 3
  /// How far back renders that left a page busy are counted.
  var timeOutWindow: Duration = .seconds(5 * 60)
  /// How long drawing pauses after them.
  var pauseAfterTimeOuts: Duration = .seconds(5 * 60)
  /// Whether a text that uses YAML anchors or aliases, in front matter or shape data, is refused
  /// before any page sees it. Off only in a test that needs a page kept busy.
  var refusesYAMLReferences = true
}
