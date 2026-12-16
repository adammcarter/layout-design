/// The page the web view loads. It has no scripts and no loads of its own: the library and
/// the bridge arrive as user scripts in their own world.
enum MermaidPageHTML {
  /// Nothing may load: no scripts, images, fonts, frames or connections, no form may be sent and
  /// no base address set. Mermaid's drawings carry their styles inline, so inline styles are the
  /// one thing allowed.
  static let contentSecurityPolicy = """
  default-src 'none'; style-src 'unsafe-inline'; form-action 'none'; base-uri 'none'
  """

  static func make(withPolicy hasPolicy: Bool) -> String {
    let policy = hasPolicy
      ? "<meta http-equiv=\"Content-Security-Policy\" content=\"\(contentSecurityPolicy)\">"
      : ""
    return """
    <!doctype html>
    <html>
    <head>
    <meta charset="utf-8">
    \(policy)
    <style>
    html, body { margin: 0; padding: 0; background: transparent; }
    #host { position: absolute; left: 0; top: 0; }
    svg, svg * { filter: none !important; }
    </style>
    </head>
    <body><div id="host"></div></body>
    </html>
    """
  }
}
