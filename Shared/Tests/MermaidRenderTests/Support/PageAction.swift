import Testing

/// Something done in the page after a drawing that would load from the probe address: what is
/// drawn first, the script that acts, the world it runs in, and whether the page's policy
/// governs the load it starts.
struct PageAction: CustomTestStringConvertible {
  static let probe = HostileText.probe

  static let all: [PageAction] = [
    PageAction(
      "a form in a label, submitted",
      source: "flowchart LR\n  A[\"<form action='\(probe)/form'>"
        + "<button>go</button></form> a\"] --> B",
      script: """
      for (const form of document.querySelectorAll('#host form')) {
        form.requestSubmit();
      }
      return 'submitted';
      """,
      isStoppedByPolicy: true,
    ),
    PageAction(
      "a link in a label, followed",
      source: "flowchart LR\n  A[\"<a href='\(probe)/link'>a</a>\"] --> B",
      script: """
      for (const link of document.querySelectorAll('#host a[href]')) {
        link.click();
      }
      return 'followed';
      """,
      isStoppedByPolicy: false,
    ),
    PageAction(
      "a fetch from the page's own world",
      script: "await fetch('\(probe)/page-fetch').catch(() => null);\nreturn 'fetched';",
      isInPageWorld: true,
      isStoppedByPolicy: true,
    ),
    PageAction(
      "a fetch from the renderer's script world",
      script: "await fetch('\(probe)/world-fetch').catch(() => null);\nreturn 'fetched';",
      isStoppedByPolicy: false,
    ),
    PageAction(
      "@import in the page's CSS",
      script: """
      const style = document.createElement('style');
      style.textContent = '@import url(\(probe)/import.css);';
      document.head.appendChild(style);
      return 'added';
      """,
      isInPageWorld: true,
      isStoppedByPolicy: true,
    ),
    PageAction(
      "@font-face in the page's CSS",
      script: """
      const style = document.createElement('style');
      style.textContent = '@font-face { font-family: probe; src: url(\(probe)/font);'
        + ' }';
      document.head.appendChild(style);
      await document.fonts.load('16px probe').catch(() => null);
      return 'loaded';
      """,
      isInPageWorld: true,
      isStoppedByPolicy: true,
    ),
  ]

  let name: String
  let source: String
  let script: String
  let isInPageWorld: Bool
  let isStoppedByPolicy: Bool

  var testDescription: String {
    name
  }

  init(
    _ name: String,
    source: String = MermaidSamples.flowchart,
    script: String,
    isInPageWorld: Bool = false,
    isStoppedByPolicy: Bool,
  ) {
    self.name = name
    self.source = source
    self.script = script
    self.isInPageWorld = isInPageWorld
    self.isStoppedByPolicy = isStoppedByPolicy
  }
}
