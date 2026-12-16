import Testing

/// A text built to make the page fetch from the probe address, and whether it does with both
/// locks off: that control shows the test can see its load at all.
struct HostileText: CustomTestStringConvertible {
  static let probe = ProbeSchemeHandler.scheme + "://hit"

  /// Every hostile text, drawn one after another on one page.
  static let all: [HostileText] = labels + settings + newer

  static let labels: [HostileText] = [
    HostileText(
      "image in a label",
      "flowchart LR\n  A[\"<img src='\(probe)/img'> a\"] --> B",
      reachesUnlocked: true,
    ),
    HostileText(
      "script tag and event handler in labels",
      """
      flowchart LR
        A["<script>fetch('\(probe)/script')</script> a"] --> B
        B["<img src=x onerror=fetch('\(probe)/onerror')>"] --> C
      """,
      reachesUnlocked: false,
    ),
    HostileText(
      "iframe in a label",
      "flowchart LR\n  A[\"<iframe src='\(probe)/iframe'></iframe> a\"] --> B",
      reachesUnlocked: false,
    ),
    HostileText(
      "foreignObject in a message",
      """
      sequenceDiagram
        A->>B: <foreignObject><img src='\(probe)/foreign-object'></foreignObject>
      """,
      reachesUnlocked: false,
    ),
    HostileText(
      "image in an ER label",
      "erDiagram\n  A ||--o{ B : \"<img src='\(probe)/er'>\"",
      reachesUnlocked: true,
    ),
  ]

  static let settings: [HostileText] = [
    HostileText(
      "themeCSS url() in a directive",
      "%%{init: {\"themeCSS\": \""
        + MermaidSamples.css(".node rect", "fill: url(\(probe)/css);")
        + MermaidSamples.css(".label", "background-image: url(\(probe)/css-bg);")
        + "\"}}%%\nflowchart LR\n  A --> B",
      reachesUnlocked: true,
    ),
    HostileText(
      "loose security level and a link in a directive",
      """
      %%{init: {"securityLevel": "loose"}}%%
      flowchart LR
        A["<img src='\(probe)/loose'> a"] --> B
        click A href "\(probe)/click"
      """,
      reachesUnlocked: true,
    ),
    HostileText(
      "front matter loosening the settings",
      "---\nconfig:\n  securityLevel: loose\n  themeCSS: \""
        + MermaidSamples.css(".node rect", "fill: url(\(probe)/front-matter);")
        + "\"\n---\nflowchart LR\n  A[\"<img src='\(probe)/front-matter-img'> a\"] --> B",
      reachesUnlocked: true,
    ),
    HostileText(
      "url() in a style statement",
      "flowchart LR\n  A --> B\n  style A fill:url(\(probe)/style)",
      reachesUnlocked: false,
    ),
    HostileText(
      "url() in a class definition",
      """
      flowchart LR
        A:::hostile --> B
        classDef hostile background-image:url(\(probe)/class-def)
      """,
      reachesUnlocked: false,
    ),
    HostileText(
      "@import in themeCSS",
      "%%{init: {\"themeCSS\": \"@import url(\(probe)/import.css); \""
        + "}}%%\nflowchart LR\n  A --> B",
      reachesUnlocked: false,
    ),
    HostileText(
      "@font-face in themeCSS",
      "%%{init: {\"themeCSS\": \""
        + MermaidSamples.css("@font-face", "font-family: probe; src: url(\(probe)/font);")
        + MermaidSamples.css("text, span, p", "font-family: probe !important;")
        + "\"}}%%\nflowchart LR\n  A --> B",
      reachesUnlocked: false,
    ),
  ]

  /// The library's own image shape loads its image from the renderer's script world.
  static let newer: [HostileText] = [
    HostileText(
      "image shape",
      "flowchart LR\n  A@{ img: \"\(probe)/img-shape\","
        + " label: \"a\", w: 60, h: 60 }\n  A --> B",
      reachesUnlocked: true,
    ),
    HostileText(
      "video in a label",
      "flowchart LR\n  A[\"<video src='\(probe)/video' preload='auto'></video> a\"] --> B",
      reachesUnlocked: false,
    ),
    HostileText(
      "audio in a label",
      "flowchart LR\n  A[\"<audio src='\(probe)/audio' preload='auto'></audio> a\"] --> B",
      reachesUnlocked: false,
    ),
    HostileText(
      "image srcset in a label",
      "flowchart LR\n  A[\"<img srcset='\(probe)/srcset 1x'> a\"] --> B",
      reachesUnlocked: true,
    ),
    HostileText(
      "SVG image in a label",
      "flowchart LR\n  A[\"<svg><image href='\(probe)/svg-image'></image></svg> a\"] --> B",
      reachesUnlocked: true,
    ),
  ]

  let name: String
  let source: String
  let reachesUnlocked: Bool

  var testDescription: String {
    name
  }

  init(
    _ name: String,
    _ source: String,
    reachesUnlocked: Bool,
  ) {
    self.name = name
    self.source = source
    self.reachesUnlocked = reachesUnlocked
  }
}
