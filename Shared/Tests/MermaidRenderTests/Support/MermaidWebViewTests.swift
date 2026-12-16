import Testing

/// Every suite that starts a real web view nests in this one, so they run one at a time and
/// stay clear of the deadline even while the rest of the test plan runs beside them.
@MainActor
@Suite(.serialized)
struct MermaidWebViewTests {}
