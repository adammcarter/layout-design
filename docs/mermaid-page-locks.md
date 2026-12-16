# Mermaid page locks

What keeps the page in `MermaidRender` ([mermaid.md](mermaid.md)) from fetching anything, what bounds how long a text keeps it busy, and how the tests prove both.

## The locks

A `.diagram` file, and so its text, is untrusted. Two independent locks:

1. **The page's Content-Security-Policy**: `default-src 'none'; style-src 'unsafe-inline'; form-action 'none'; base-uri 'none'`. No scripts, images, media, fonts, frames, connections or form posts; Mermaid's inline styles are allowed. The page has no scripts of its own: the library and the bridge arrive as `WKUserScript`s.
2. **A lock outside the page**: a `WKContentRuleList` that blocks every URL, and a navigation delegate that lets the page's first load through and refuses every navigation after it.

The outside lock alone stops every load tested. The policy alone stops every load a text can cause, the library's image shape (`A@{ img: ... }`) included, but governs neither a navigation nor a `fetch` started from the renderer's own script world: only the outside lock holds for those. Nothing in a text starts either, since no script from it runs and nothing is clicked.

More stands in front of the locks:

- Mermaid runs with `securityLevel: 'strict'`, so its sanitiser drops scripts, event handlers and iframes from labels.
- Mermaid's `secure` list stops directives and front matter from changing `securityLevel`, `startOnLoad`, `maxTextSize`, `suppressErrorRendering` and `maxEdges`. They may change the theme, fonts and `themeCSS`.
- `themeCSS` is CSS the text chooses. Mermaid's sanitiser only checks that its braces balance; the library then parses it with the browser's CSS parser and puts every rule under the drawing's id. That drops `@import` and `@font-face`, and a rule written to close the scope early stays inside it. Any `url()` it keeps is stopped by the locks.
- The library and the bridge run in their own script world (`WKContentWorld` "MermaidRender"). Nothing in the page can reach them.
- `bindFunctions` is never called, so `click` callbacks never bind.

The tests prove the locks with a test-only URL scheme handler that records every load of a probe address (`matrix:`). `MermaidRenderer+LockTests` draws every `HostileText` with each lock alone and both; with both off, each text that can load reaches the probe. `MermaidRenderer+PageActionLockTests` does what no text can (submits a form, follows a link, fetches from either world, adds CSS) under each combination. A `<video>` or `<audio>` never asks the scheme handler, even unlocked, so the tests cannot see media loads. `MermaidRenderer+DirectiveTests` checks that a directive cannot bring shadows back, loosen the security level or style outside the drawing.

## What each lock stops

Measured by the tests, for every load that reaches the probe with both locks off:

| Load | Policy alone | Outside lock alone |
|---|---|---|
| An image in a label (`src`, `srcset`, SVG `image`), also in an ER label | stopped | stopped |
| The library's image shape | stopped | stopped |
| `url()` in `themeCSS` from a directive or front matter | stopped | stopped |
| `url()`, `@import` or `@font-face` in the page's own CSS | stopped | stopped |
| A form in a label, sent | stopped | stopped |
| A `fetch` from the page's world | stopped | stopped |
| A link in a label, followed (a navigation) | not stopped | stopped |
| A `fetch` from the renderer's script world | not stopped | stopped |

These load nothing even with both locks off: script tags, event handlers and iframes in labels, an image in a sequence message, `url()` in `style` or `classDef`, `@import` and `@font-face` in `themeCSS`, and media.

## Busy pages

Closing a page at the deadline lets go of its web view, but its content process keeps a core busy until its script ends or the program quits; nothing public ends it sooner. Two defences:

1. **YAML anchors and aliases are refused** with `cannotDraw` before any page sees the text (`MermaidYAMLReferences`): nested aliases keep a page busy for minutes (seven kanban cards with aliases seven deep: 19 s). Mermaid reads YAML in two places, and both are scanned, on Unicode scalars as the YAML parser reads them:
   - **Front matter** (`MermaidFrontMatter`): from a first non-blank line that starts `---` (after spaces) to the next line that is the same indent, `---` and nothing after it but what JavaScript's `\s` matches, or to the end. As in Mermaid, only a line feed or carriage return ends a line, and the first filled line after the opening belongs to the block even when it is `---`.
   - **Shape data** (`MermaidShapeData`, the `@{ ... }` of flowcharts, sequence diagrams and kanban boards): from every `@{`, wherever it stands, even inside a label, to the first `}` after it outside double quotes, or to the end. That is as far as the flowchart and kanban readers go and never shorter than the sequence reader, which stops at the first `}`. Overlapping blocks are scanned as one, in one pass.

   In either, a `&` or `*` that starts a word (at a line's or block's start, or after any space, `[`, `{`, `,`, `:`, `"`, `'` or `>`) refuses the text unless the next scalar is a tab, space, line feed, carriage return or one of `,[]{}`, the only ones that end a name in the bundled parser. Quotes and comments are not looked at, so `title: "&a"` and `A@{ label: "&a" }` are refused too, and the sentence says so. `R&D`, `a * b`, `"a & b"` in shape data, `**bold**` in a markdown label, and everything outside both (`A & B`, `*--`, `}o--o{`) draw.
2. **Drawing pauses after repeated busy pages.** A busy page is a render that ran out of time, or whose page failed after it was given the text (its content process ended, say). After 3 within 5 minutes (a sliding window), every render is refused at once with `paused` for 5 minutes, and no page starts (`MermaidRendererSettings`, injected clock). Nothing else is counted or resets the count: a picture or `cannotDraw` in between leaves it, a page that failed before it had the text is not counted, and neither are refusals before a page or a cancellation. The pause is as long as the window, so the busy pages that caused it have aged out when it ends. The app and the tool do not keep `paused` as a text's answer: they ask again when the figures are next shown or the next call comes.

The limit that remains: at most three page processes per five minutes can be left busy by slow texts, each until its script finishes or the program quits. The breaker is one per renderer, so one per process. `get_picture` also starts no new block after 20 s of drawing ([agent-tool.md](agent-tool.md)).

Tests: `MermaidFrontMatterTests` and `MermaidShapeDataTests` (the scans, the review's bypasses included), `MermaidRenderer+FrontMatterTests` (refused at once with no page, the other uses of `&` and `*` draw), `MermaidTimeOutBreakerTests` and `MermaidRenderer+BreakerTests` (a busy text, the check off through `refusesYAMLReferences`, timed out on a manual clock; a page ended through its navigation delegate).
