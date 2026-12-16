# Architecture

layout-design is a diagram canvas that a person and an agent share. The code is all Swift, in three parts: the App a person uses, the Shared engine that holds what a diagram is, and the Agent an AI agent reaches a diagram through. The Agent part is the `canvas` program and the Claude Code plugin that ships it.

## The three parts

```text
   App ───────▶ Shared ◀─────── Agent
```

| Part | What it holds | Where |
|---|---|---|
| App | Windows, menus, the canvas view. Apple-only code is allowed. | `App/`: the thin Xcode project `LayoutDesign.xcodeproj` and the package `AppModules` |
| Shared | What is true whoever is asking: the diagram, its rules, layout, editing behaviour, the saved file, and drawing a diagram to pixels. | `Shared/`: the package `Shared` |
| Agent | The agent's command-line tool and the plugin that ships it. | `Agent/`: the package `Agent` |

One workspace at the repository root, `LayoutDesign.xcworkspace`, holds the app project, `AppModules`, `Shared` and `Agent`. Each package has one module (target) per layer, not one package per layer. See [building-and-testing.md](building-and-testing.md) for how to open and build it.

## Shared

Shared has a core of plain Swift and an edge where Apple code is allowed.

```text
  core (plain Swift)

   CorePresets      CoreBehaviour
        │           │           │
        ▼           ▼           ▼
        CoreDiagram         CoreLayout
              │                 │
              ▼                 ▼
              └──▶ CoreGeometry ◀┘

  edge (Apple frameworks allowed)

   DiagramFiles ──▶ CoreDiagram, CoreGeometry
   CanvasRender ──▶ CoreBehaviour, CoreDiagram, CoreGeometry
   DiagramPictures ──▶ DiagramFiles, CanvasRender, CoreBehaviour, CoreDiagram
   MermaidRender     (no module of ours)
   AgentPresence     (no module of ours)
```

| Module | What it is for | May use |
|---|---|---|
| `CoreGeometry` | `Point`, `Size`, `Rect`. | nothing |
| `CoreDiagram` | The diagram's data and rules, and the edits that change it. See [diagram-model.md](diagram-model.md). | CoreGeometry |
| `CorePresets` | The words (kinds, colour names) and the plain properties each stands for. | CoreDiagram |
| `CoreLayout` | Where boxes, notes and routes go (`Arrangement`, `Routing`, `RoomSearch`). Knows nothing about diagrams: it works on boxes and links. | CoreGeometry |
| `CoreBehaviour` | Select, drag, snap, undo, clipboard and what to draw: `CanvasSession`, `CanvasHistory`, `DiagramScene`, `DrawingRules`. | CoreDiagram, CoreGeometry, CoreLayout |
| `DiagramFiles` | Reads and writes a `.diagram` file (`DiagramFile`). | CoreDiagram, CoreGeometry, Foundation |
| `CanvasRender` | Turns a `DiagramScene` into pixels, on screen and as a picture file (`ScenePainter`, `ScenePicture`, `CanvasPalette`), works out how items are painted while a change plays (`CanvasMotion`) and the order changes play in (`MotionQueue`), and measures text (`CoreTextMeasurer`). | CoreBehaviour, CoreDiagram, CoreGeometry, Core Graphics, Core Text, ImageIO, SwiftUI; AppKit for fonts and icons |
| `DiagramPictures` | The one picture maker, for `get_picture` and Quick Look: a diagram or `.diagram` file to a picture (`DiagramPicturer`, `DiagramFilePicturer`). See [quick-look.md](quick-look.md). | DiagramFiles, CanvasRender, CoreBehaviour, CoreDiagram, Foundation |
| `MermaidRender` | Turns Mermaid text into a one-page vector PDF (`MermaidRendering`, `MermaidRenderer`, `MermaidPicture`). The only module that touches a web view and the bundled Mermaid library. See [mermaid.md](mermaid.md). | Foundation, WebKit, Core Graphics |
| `AgentPresence` | The live notes an agent's tool sends the app: who is here, which diagrams it has open, what it is doing (`PresenceMessage`, `DiagramFingerprint`), and the Mac's channel for them (`DistributedPresenceChannel`). AgentMCP sends them; AppUI hears them. | Foundation, CryptoKit |

The core is meant to run on every platform, the web included, so it stays free of Apple frameworks. The edge may use them.

## App

```text
   QuickLookPreview, QuickLookThumbnail (extensions) ──▶ Shared (DiagramPictures)
   LayoutDesign (app target) ──▶ AppUI ──▶ CanvasView
                                   │           │
                                   ├───────────┴──▶ Shared (CanvasRender and the core)
                                   └──────────────▶ Shared (MermaidRender, AgentPresence)
```

| Module | What it is for | May use |
|---|---|---|
| `CanvasView` | The one custom view: pointer, keyboard and trackpad in, drawing out (`DiagramCanvas`, `CanvasZoom`). | CanvasRender, CoreBehaviour, CoreDiagram, CoreGeometry |
| `AppUI` | Windows, toolbar, menus, popovers, the zoom pill and the edit bar, all system controls; the document (`DiagramDocument`), each window's model (`LiveDiagram`), its figures' pictures (`FigurePictures`) and the app's list of connected agents (`ConnectedAgents`). | CanvasView, CanvasRender, DiagramFiles, CoreBehaviour, CoreDiagram, CorePresets, MermaidRender, AgentPresence |

The app target holds only `LayoutDesignApp`, which starts `AppUI`'s `DiagramViewerScene`, plus the app icon (`AppIcon.icon`), the asset catalogue and `Info.plist`.
The app holds the open diagrams. The Mac's document system owns each file: `DiagramDocument` is a `ReferenceFileDocument` that reads and writes through DiagramFiles. Each window's `LiveDiagram` holds the diagram it shows, the pointer session and the window's history, and hands every committed change to the document. [document.md](document.md) has why it is a `ReferenceFileDocument`.

## Agent

The agent's tool and the Mac app are two parallel entry points over Shared. They meet at the `.diagram` file. Beside it runs one one-way signal, for display only: the tool's live notes through AgentPresence, which carry no path and no content; the app shows who is connected and changes nothing because of them. [agent-tool.md](agent-tool.md) has how the tool works.

```text
   canvas ──▶ AgentCLI ──▶ AgentMCP ──▶ Shared (CoreGeometry, CoreDiagram, CorePresets,
                                               CoreBehaviour, DiagramFiles, CanvasRender,
                                               DiagramPictures, MermaidRender, AgentPresence)
```

| Module | What it is for | May use |
|---|---|---|
| `AgentMCP` | The tools, the runner that does each call, edit news, pictures, and the MCP server (`AgentMCPServer`). | CoreGeometry, CoreDiagram, CorePresets, CoreBehaviour, DiagramFiles, CanvasRender, DiagramPictures, MermaidRender, AgentPresence, Foundation, MCP |
| `AgentCLI` | The commands `canvas mcp`, `canvas hook prompt` and `canvas watch`, and the reader each works for. | AgentMCP, ArgumentParser, Foundation |
| `canvas` | The one program: it parses its arguments and runs the command. | AgentCLI, ArgumentParser |
| `Agent/Plugin` | The Claude Code plugin that ships the program. | runs `canvas` |

## Rules that bind modules

- A module whose name starts with `Core` imports only other `Core` modules: never Foundation, never anything else. The SwiftLint rule `core_imports_only_core` enforces it and refuses the commit.
- Only AppUI and AgentMCP use MermaidRender. CanvasRender, DiagramPictures and the core never do: a figure's picture is handed to the painter from outside.
- App and Agent each depend on Shared, never on each other. Shared depends on neither.
- Dependencies point one way, as in the diagrams above. A new module or a new edge between modules is a structural change and is proposed before it is built.
- The diagram's data has no separate models module. Any module may read a `Diagram`; the only way to change one is `Diagram.applying(_:)` with `DiagramEdit` values.
- CoreDiagram stays general: shapes, connectors, notes and figures with plain properties. Kinds and colour words live in CorePresets.
- How a value is spelled on disk lives in DiagramFiles, never in the core.
- `CanvasPalette` repeats the presets' grey tint, which CanvasRender cannot see. Change both together.
- Folders inside a module go by kind, then by feature, and tests mirror sources.

## Known limits

- CanvasRender is Mac-only in two places. `TextStyle` takes its fonts from AppKit, so the module does not yet build for iOS or visionOS. SF Symbol icons are painted only where AppKit is present.
- The `canvas` binary is not in the repository: `scripts/package-app` puts it in the app at `Contents/Helpers/canvas`, where it uses the app's own Mermaid bundle, and the plugin's `libexec/canvas` launcher runs it.
