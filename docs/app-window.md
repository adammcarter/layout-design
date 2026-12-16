# The app window, pan and zoom

A document-based SwiftUI app: each diagram file opens in its own window or tab, the canvas edge to edge under the Mac's own title bar and toolbar, a few floating controls over it.

## The window

```
+--------------------------------------------------------------+
| title bar (Mac's own)  [Box Shape Text Note Connect]  [Undo Redo Agents] |
+--------------------------------------------------------------+
|                                                              |
|                 canvas (DiagramCanvas)                       |
|          pans and zooms, runs under the title bar            |
|                                                              |
| [- 100% +]          [ selection bar ]                        |
+--------------------------------------------------------------+
   zoom pill            only while something is selected
```

| Part | Type | Notes |
|---|---|---|
| Scene | `DiagramViewerScene` | A `DocumentGroup` of `DiagramDocument`. Adds zoom, grid, Insert, Arrange and Export commands. |
| Window | `DiagramWindow` | Owns the window's `LiveDiagram` and `CanvasZoom`. |
| Toolbar | `DiagramToolbar`, `ToolbarAction` | System toolbar items; each button mirrors an Insert or Edit menu item, except Agents. || Zoom pill | `ZoomPill`, `ZoomMenu` | Bottom-left, glass capsule. |
| Selection bar | `SelectionBar` | Bottom middle, laid out with the pill by `BottomBarsLayout`. |
| Changes chip | `ChangesChip` | Top middle, while changes wait out of view. |
| Pictures | `FigurePictures` | Figures' pictures for the canvas ([mermaid.md](mermaid.md)). |

New, Open, recent files and Finder double-clicks are the system's; no sidebar.
## Connected agents

One `ConnectedAgents`, started with the first window, is in every window's environment. It hears agents' notes ([agent-tool.md](agent-tool.md)) under `AgentRoster`'s rules: a note adds or refreshes its agent; `leaving`, 12 s of silence or a gone process removes it; 20 at most. A window shows the agents whose open diagrams include its file's `DiagramFingerprint`; a never-saved document has none.

The Agents button (`AgentsButton`, `sparkles`) is plain with none and in the accent colour with any; its tooltip and label count them ("2 agents connected"). Its popover (`AgentsPopover`, never scrolling) lists agents in connection order, a repeat numbered ("Claude Code 2"), each over what it does here until 3 s after `idle` ("Adding Refunds and 3 more", else "Idle"), or a dimmed "No agents connected", then the system's Follow changes switch (`CanvasZoom.followsChanges`, [outside-changes.md](outside-changes.md)), then Recent Changes. Ids show only as titles (`ActivityWording`). Notes change no diagram, file or setting.

**Recent Changes** (`RecentChanges`, `ChangeWords`): each change from outside, newest first ("Added Refunds"); over 8 lines become one ("Changed 34 items"); 50 are kept in memory; the newest 10 show, the rest are counted. A `ChangeKind` picks its symbol. A line naming an item is a plain button: `CanvasZoom.show(_:)` glides to it (for an arrow, its boxes) and rings it once; others are dimmed.

**Flags**, each agent's coloured outline and name tab on the items it is working on: [agent-flags.md](agent-flags.md).

## Custom parts

Everything else is a system control. The only custom parts (a new one needs sign-off):

- the canvas itself;
- the floating zoom pill;
- the changes chip under the toolbar;
- the edit bar, floating glass at the bottom middle, for what is selected;
- the hidden toolbar background, so the canvas shows behind the glass;
- the kind grid inside the "Add a Box" popover.

## File type and identifiers

| What | Value |
|---|---|
| App bundle id | `com.adammcarter.LayoutDesign` |
| File type | `com.adammcarter.layout-design.diagram`, extension `.diagram`, conforms to `public.json` |
| Swift name | `UTType.layoutDesignDiagram` |

The Info.plist exports the type. Sandboxed: read-write access to files the person opens, and outgoing connections (`ENABLE_OUTGOING_NETWORK_CONNECTIONS`, `project.xcproj`) for the Mermaid web view.

A refused file gets the system's alert, "The document could not be opened", then one plain sentence: `DiagramFileError`'s `failureReason`, never its description.

## Pan and zoom

The canvas is AppKit's scroll view (`CanvasScrollView`, inside `DiagramCanvas`): SwiftUI's cannot zoom. Two fingers pan and a pinch zooms; click-drag never pans.

```
ZoomPill / ZoomMenu --+
View menu commands ---+--> CanvasZoom --> CanvasScrollView <-- pinch, pan
Toolbar, menus -------+       ^                  |
                              +---- follow ------+   (scale kept in step)
```

`CanvasZoom` is the public zoom object, one per window. Controls call it; the canvas reports every zoom back so its properties stay current. During a glide `scale` reads its target, so a second click steps on.

**Opening.** A diagram opens at 100%, centred on an axis where it fits, else from its left or top edge. `CanvasScrollView.Following` meets a resize: `opening` places it as it opened, `whole` keeps it fitted, `person` (after a pan, zoom or moving drag) leaves it be.
**Changes from outside**, and the glides of the changes chip and Recent Changes: [outside-changes.md](outside-changes.md).

**Stops and limits** (`ZoomSteps`): a pinch rests anywhere between the limits; a zoom within a hair of a stop counts as on it.

**Controls.** The pill has Zoom Out, the percentage (a system menu of the stops, then Zoom to Selection and Zoom to Fit: `ZoomListEntry`) and Zoom In. The View menu adds Actual Size (`ZoomCommand`, `ViewCommands`) for the front window. Zoom to Fit never goes above 100%; both fits stay above the floating bars (`coveredBottom`).

**Motion.** A control's zoom glides; the percentage rolls (`ZoomMotion`). A pinch or pan ends a glide; a pinch never glides. With Reduce Motion on nothing glides or rolls, and a change from outside only fades.

**Grid.** A dotted grid behind the diagram, switched by View > Show Grid: [grid.md](grid.md).

**Roaming.** The view roams past the drawing until only a strip is left: `RoamAxis` works out the limits, `RoamingClipView` applies them. No elasticity.

Each window has its own zoom; none is saved.

## Rules

- No pan or zoom state lives in `Shared`.
- `RoamingClipView.documentRect` and `constrainBoundsRect` must give exactly the same limits. AppKit takes a swipe's range from `documentRect`.
- The room is measured with the scroll view's content insets, never the clip view's (AppKit divides those by the zoom).
- Each frame of a glide is placed from where the glide began, never from the frame before, so pixel rounding cannot add up.
- The drawing is drawn again at each new zoom (`SceneDrawingView.drawAgain`), so icons stay sharp. A pan does not redraw.
- Pass `NSAnimationContext.runAnimationGroup` its completion handler by label; with a trailing closure alone Swift picks the async overload.

## Where the code is

- `AppUI` (`App/AppModules/Sources/AppUI`): the scene, window, toolbar, connected agents, zoom pill, changes chip, zoom menu and commands.
- `CanvasView` (`App/AppModules/Sources/CanvasView`): `DiagramCanvas`, `CanvasScrollView`, `CanvasZoom` and what they use.
- The app target (`App/LayoutDesign`) starts `DiagramViewerScene` and holds the Info.plist.

## How it is tested

`CanvasViewTests` and `AppUITests` cover the zoom model, stops, commands, roaming limits, centring, connected agents, flags and Recent Changes.
## Known limits

- An item still arriving can already be hit, selected or snapped to.
- A right-to-left layout with a scroll bar on the left is not handled.
- One canvas view handed a different diagram keeps the first one's view state.
