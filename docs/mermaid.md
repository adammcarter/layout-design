# Mermaid rendering

`MermaidRender` turns Mermaid text into a finished vector picture. It is the only module that touches a web view or the Mermaid library, and uses only Foundation, WebKit and Core Graphics.

## What it offers

| Name | What it is |
|---|---|
| `MermaidRendering` | The protocol: `render(_:appearance:) async throws(MermaidRenderError) -> MermaidPicture`. |
| `MermaidRenderer` | The real one, a main-actor class. `MermaidRenderer()` finds the bundled library by itself. |
| `MermaidPicture` | `pdf` (one page, vector, transparent background) exactly `width` by `height` points. |
| `MermaidAppearance` | `light` or `dark`: the canvas the picture sits on. |
| `MermaidRenderError` | `blank`, `tooLong(limit:)`, `cannotDraw(message:)`, `libraryMissing`, `timedOut`, `webViewFailed(reason:)`, `tooLarge`, `cancelled`, `paused`. Each has a plain sentence. |

## How a render works

```text
  render(text, appearance)
      │  blank? over 20,000? YAML anchors or aliases? paused? ──▶ refused at once
      ▼
  queue: one render at a time (a cancelled caller leaves it)
      │
      ▼
  race: deadline (15 s, injected Clock) and the caller's cancellation
      │
      ├─ no page yet ──▶ start one: offscreen WKWebView, page from a string,
      │                  library and bridge as user scripts in their own world
      ▼
  mermaidStartDiagram(request, text, theme)   (in the page, returns at once)
      │  parse ──▶ Mermaid's message (at most 500 UTF-16 units) ──▶ cannotDraw
      │  render ──▶ SVG into #host, size read back
      ▼
  answer posted back through a script message handler
      │  size not finite or over 16,000 a side ──▶ tooLarge
      ▼
  WKWebView.createPDF(rect: 0, 0, width, height, transparent)
      │  over 8 MB ──▶ tooLarge
      ▼
  MermaidPicture: width and height read from the PDF's own page
```

- **One web view, reused**, never in a window. The module never touches `NSApplication` and prints nothing, so stdout tools can use it.
- **Replaced after 20 renders**, which keeps the web content process near 300 MB (it grows about 10 MB per large render) at the cost of one page start (0.5 to 1.5 s) in twenty; also after a timeout, a cancellation, a web view failure, or when its content process ends.
- **Nothing awaits the web view.** Each call to it (the start of a drawing, a script, the PDF, the load) hands over a completion and waits on a continuation the page holds. Closing the page ends every wait and lets go of the web view, even while Mermaid is busy.
- **The deadline covers the whole render**, a cold start included. At the deadline the render gives `timedOut`, or `webViewFailed` when the text never reached a page, and the page is closed. Its content process can stay busy after that; how that is bounded: [mermaid-page-locks.md](mermaid-page-locks.md).
- **Cancellation**: a caller cancelled while waiting its turn leaves without drawing; one cancelled while drawing gets `cancelled` at once, and its page is closed.
- **Only the answer in flight is taken.** An answer for any other request, unknown or stale, is dropped and never kept.
- **Errors drawn as pictures are failures.** The bridge refuses text over Mermaid's own size limit and any picture whose role is `error`, and turns `suppressErrorRendering` on, so a bad text always throws.

## What the page may fetch, and how long it stays busy

Nothing a text can cause: the page's Content-Security-Policy and a lock outside it each stop every load. YAML anchors and aliases are refused, and drawing pauses after repeated busy pages: [mermaid-page-locks.md](mermaid-page-locks.md).

## Looks

- **Themes**: Mermaid's `default` for `light` and `dark` for `dark`.
- **Font**: the system font, so text matches the app.
- **No shadows** (bitmaps in a PDF): `filter: none !important` on every element, from the page's stylesheet and again from `themeCSS`.
- **Background**: transparent.

## How the app gets its pictures

```text
  DiagramWindow ──▶ FigurePictures ──▶ LazyMermaidRenderer
       ▲                  │
       └── pictures ◀─────┘   by figure id, handed to DiagramCanvas
```

- **One renderer**: `LazyMermaidRenderer`, the environment's default (`mermaidRendering`), one per process, makes the real one at the first ask.
- **One model per window**: `FigurePictures` is shown the figures and the window's appearance when either changes. A Mermaid figure is pending, then drawn or failed with the error's sentence; another notation fails with a plain sentence, never asked.
- **Asked once**: answers are kept by text and appearance, so a repeated text, undo, reload or appearance switched back asks nothing. A time-out or a picture too large is kept; a web view failure, cancellation or `paused` is not. Answers are kept for every text shown and the 8 most recent others (`keptOtherAnswers`).
- **Cancelled when unwanted**: a render no card wants any more is cancelled, and every render is cancelled when the model goes with its window.
- **Old until new**: a changed text or appearance keeps its picture until the new one comes; a gone figure's picture is dropped.
- **Nothing written**: no document change, history or undo step, and never a figure's size.

## Limits

| Limit | Value | Why |
|---|---|---|
| Longest text | 20,000 UTF-16 code units (`maximumSourceLength`), checked before any web view | Mermaid counts this way |
| Picture side | 16,000 points (`maximumPictureSide`), checked before the web view takes that size | eight times the largest card, which the painter fits it to |
| PDF | 8 MB (`maximumPDFBytes`) | real pictures are tens of kilobytes |
| Figures in a diagram | 100 (`Diagram.maximumFigureCount`) | each is a drawing |
| Deadline | 15 s per render, cold start included | `MermaidRendererSettings` |
| Renders per web view | 20 | memory, above |
| Pause | 5 minutes after 3 busy pages within 5 minutes | busy page processes |
| Mermaid's message | 500 UTF-16 units, bridge and Swift | it can quote the text |

## Where the library is found

`MermaidLibraryLocator` finds `Shared_MermaidRender.bundle` by hand, never through `Bundle.module`, which calls `fatalError` when it is missing. It looks in an app's resources, beside the program with its links resolved (never the folder it was started from), in `Contents/Resources` when that folder is an app's `Contents/Helpers`, and beside the binary holding the module, where a test run finds it; never in the working directory. A missing bundle gives `libraryMissing`. The bundle holds `Mermaid/mermaid.min.js`, `Mermaid/MermaidBridge.js` and `Mermaid/LICENSE`, under `Contents/Resources/` on the Mac or not.

## The library

The official `mermaid.min.js` 12.4.1 from the npm package `mermaid@12.4.1` (MIT, licence in `LICENSE` beside it): 5,757,583 bytes, SHA-256 `9b5293fd4b93ee841010d1089147c585d2a29a7f9605070d2a0d8d3c32f90820`. To update it, replace both files and run the tests.

## What a release must ship

- **Beside `canvas`**: the folder `Shared_MermaidRender.bundle`, copied whole from the same build, beside the binary. Without it every render gives `libraryMissing` and the other tools still work; a bundle from another build can give `webViewFailed`.
- **In the app**: Xcode copies the bundle into `Contents/Resources`, and `canvas` in `Contents/Helpers` uses that one copy. The sandboxed app needs `com.apple.security.network.client`, without which the web view does not start; the app target sets `ENABLE_OUTGOING_NETWORK_CONNECTIONS` in `project.xcproj`.

## Running in a command-line program

A program with an `async` main can render while nothing blocks the main thread. A first render takes 0.45 to 1.1 s, later ones 11 to 64 ms. `canvas mcp` starts its renderer at its first render; the hook and watcher never render.

## Known limits

- Written to build for iOS and visionOS (no AppKit), but only built and run on the Mac.
