# The diagram model

A diagram is a title, a flow direction, and four lists: shapes, connectors, notes and figures. `CoreDiagram` holds plain values with no knowledge of architecture; words such as "service" live in `CorePresets`, the file in `DiagramFiles`.

## The data

```text
  Diagram
  ├─ title, direction (down | right: a hint for auto-layout)
  ├─ shapes      DiagramShape     ── container ──▶ a frame shape
  ├─ connectors  DiagramConnector ── from, to ───▶ shapes
  ├─ notes       DiagramNote      ── pinnedTo ───▶ a shape or connector (optional)
  └─ figures     DiagramFigure    (stands alone)
```

`DiagramShape` has a `form` (rectangle, ellipse, diamond, frame, textOnly), texts and plain style values. `DiagramConnector` joins two shapes with a label, a line and two heads. `DiagramNote` is text, optionally pinned. Style values are plain. Empty text means none. Only frames hold shapes.

`DiagramFigure` is a picture drawn whole from text: a title, a `notation` (never interpreted), a `source` and a required `size`. Nothing connects to, pins to or holds it.

`DiagramPosition` is a point plus `isPlacedByPerson`. No position means the item waits for auto-layout; no size means a shape fits its text. Auto-layout never moves an item a person placed.

`presetName` remembers which preset made an item; CoreDiagram never reads it.

## Ids

`ItemIdentifier` is a readable slug, not a UUID, made only through `init(validating:)`; `PresetName` and `FigureNotation` share its syntax. New ids, free across all four lists, come from `newShapeIdentifier(titled:)` ("Orders DB" gives `orders-db`), `newConnectorIdentifier(from:to:)` (`web--api`) and `newNoteIdentifier()` (`note-1`); a taken id gets `-2`, `-3` and on. `newFigureIdentifier(titled:fallback:)` slugs the title, or numbers the fallback from 1 (`sketch-1`).

## Rules every diagram satisfies

A `Diagram` is read-only from outside and made either empty or checked, so a broken diagram cannot exist. `DiagramValidator` checks, in order:

1. At most `Diagram.maximumFigureCount` (100) figures.
2. Every id is used once across all four lists.
3. Both ends of a connector are shapes that exist.
4. A shape's container exists, is a frame, and forms no loop.
5. A note's pin, if any, is an existing shape or connector.
6. A text-only shape has a title that is not just white space.
7. A figure's source is not blank and fits `Diagram.maximumFigureSourceLength` UTF-16 units, its title `maximumFigureTitleLength`, as Mermaid counts.
8. Numbers are sane: colours from 0 to 1, widths and radii finite and not negative, positions finite, sides within `Diagram`'s limits.

The first broken rule throws a `DiagramError` with its ids.

## Edits

`Diagram.applying(_:)` is the only way to change a diagram. It takes a list of `DiagramEdit` values:

`DiagramEdit` sets the title or direction, adds, inserts, changes, moves, resizes, removes or reorders an item. A nil position sends an item back to auto-layout; a nil size fits a shape to its text. A figure's size changes through `changeFigure`, never `resize`.

Edits run in order on a draft, each checked at its turn, then the result against every rule. Any refusal throws and changes nothing.

Removing a shape takes its connectors and every note pinned to any of them. Removing a connector takes its notes. A note or a figure goes alone. Shapes inside a removed frame move up to the frame's own container, in order.

`Diagram.reversing(_:)` returns the edits that undo a batch exactly, list order included. `CanvasHistory` builds undo on it.

## What changed between two diagrams

`DiagramDifference(from:to:)` compares two diagrams by id: the title and direction, and per list the items added, removed and changed, and any reorder.

A changed item keeps both versions and names its `ChangedParts`; a figure's title or source is `text`, its notation `structure`. A position counts as `moved` only when the new one is placed by a person at another point; any other position change is `laidOut`, which `isNoticeable` ignores.

`connectorsRemoved(withShape:)` and `notesRemoved(with:)` tell what went with a removed shape or connector.

## Presets

`CorePresets` turns words into plain properties and reads them back.

| Preset | Words | Sets |
|---|---|---|
| `ShapePreset` | person, client, service, datastore, queue, external, component, group, rectangle, rounded, ellipse, diamond, text | form, corner radius, icon, fill, outline, preset name |
| `ConnectorPreset` | sync, async, data, depends, plain | line, heads, preset name |
| `ConnectorEnds` | end, none, both | which ends have a head |
| `BadgePreset` | new, changed, removed | the badge, and crossed out for removed |
| `ColorName` | gray, blue, green, yellow, orange, red, purple | fill and outline colour, on any shape |
| `FigurePreset` | mermaid | a figure's notation |

Every value a preset writes comes from `Palette`. Reading back, the kind comes from `presetName`; a status or colour needs an exact match, so a restyled item keeps its kind and loses any word it no longer matches.

## How colour is saved

A colour is saved only when chosen.

- A kind, a colour word and a status save their colours, so a file draws correctly without presets.
- Groups, plain shapes and connectors save none; the app draws them in `CanvasPalette`.
- A badge always has a colour.
- A saved colour is drawn as saved, in light and dark, with no dark-mode formula.

`DrawingRules` in CoreBehaviour is the one place where what is drawn differs from what is saved (icons, badges, crossed-out items).

## The saved file

`DiagramFile` reads and writes one diagram per `.diagram` file: JSON with a `"format"` of `DiagramFile.formatVersion`.

- The file is the diagram as CoreDiagram holds it: `presetName`, never kind words. An unsaved colour has no key.
- Only the diagram is saved, no zoom, selection or history.
- The same diagram always gives the same bytes: keys sorted, pretty-printed, item order kept, empty values left out (no `"figures"` key without figures).
- Reading is strict: anything unknown, mistyped or breaking a rule is refused with a `DiagramFileError` naming where, such as `figures[0].size`. Nothing is half-opened.
- Errors never carry file text: a bad id, preset name or notation is `malformed` at its place (`shapes[0].id`); an oddly named unknown field, by its holder.

A program outside the app reaches a file through `CoordinatedDiagramFile` (behind `DiagramFileReading` and `DiagramFileUpdating`), using file coordination. `updateDiagram(at:startingFrom:by:)` reads, changes and writes in one coordination, writing nothing when the change throws or alters nothing. Failures are a `DiagramFileAccessError`; [agent-tool.md](agent-tool.md) has the agent's use.

- Reading uses the default options, so an app with the file open saves the person's edit first. Never `.withoutChanges`: it reads stale content.
- An update writes with `.forMerging`, so the app saves the person's edit before the update reads. With the default option the reload drops that edit.
- Writing is always a coordinated write, so an open window reloads. Never a plain write: no window notices it.
- A read or update still waiting for an app at its deadline is cancelled, writes nothing and throws `timedOut`.

## Where the code is

`Shared/Sources/CoreDiagram`, `Shared/Sources/CorePresets` and `Shared/Sources/DiagramFiles` (one record type per item).

## How it is tested

`CoreDiagramTests`, `CorePresetsTests` and `DiagramFilesTests` cover each rule, edit, preset and file refusal. Coordination options are checked through a recording coordinator; that an open app saves first, in the VM.

## Known limits

A connector between two very long ids keeps little of its far end in its id.
