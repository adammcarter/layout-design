# The document

The Mac's document system owns each diagram file. `DiagramDocument` is the only code that reads or writes the file; `LiveDiagram` is the only code that changes what the document holds.

## The parts

```
 pointer, menus, toolbar
          |
          v
   LiveDiagram (one per window, main thread)
     | apply edits under the diagram's rules
     | hold(after) ---------------------> DiagramDocument
     | record in CanvasHistory                (committed Diagram behind a Mutex)
     | registerUndo + setActionName --->  document's UndoManager
          |                                       |
          v                                       v
     scene redrawn                     system: "Edited", autosave,
                                       snapshot -> fileWrapper -> DiagramFile
```

| Type | Job |
|---|---|
| `DiagramViewerScene` | `DocumentGroup` of `DiagramDocument`; a window per document. |
| `DiagramDocument` | Holds the last committed `Diagram`; reads and writes through `DiagramFile`. |
| `DiagramWindow` | Loads the document into its `LiveDiagram`. |
| `LiveDiagram` | Commits edits, owns the window's `CanvasHistory`, registers undo. |

All are in AppUI; `CanvasHistory` is in CoreBehaviour and `DiagramFile` in DiagramFiles.

## The document

`DiagramDocument` holds only the diagram as last committed, behind a `Mutex`. It makes no assumption about its thread, because the system calls it off the main thread for open, autosave and close, and on it for reload, duplicate and revert. Its initialisers have no side effects, because the system runs the new-document closure before every open.

File > New makes an empty diagram that flows down. A refused file throws a `DiagramFileError`, whose `failureReason` the system's alert shows. Contents the system does not hand over (`regularFileContents` nil) are `cannotRead`, never "not a diagram".

The app uses `ReferenceFileDocument`: the newer `Document` protocol freezes the main thread on Duplicate, Revert, Browse All Versions and an outside coordinated save. It is soft-deprecated, with no compiler warning.

## How an edit is committed

Every change ends in one `LiveDiagram` `apply` step:

1. Apply the edits under the diagram's rules. A refused batch changes nothing.
2. Show the result and hand it to the document (`DiagramDocument.hold`).
3. Record the step in `CanvasHistory`.
4. Register one undo step on the document's undo manager, named with `setActionName`.

All four happen synchronously, in the edit's own event. Nothing commits without an editable document and an undo manager (`LiveDiagram.canCommit`, all observed, so Undo read before `load` updates).

## Undo and redo

`CanvasHistory` holds every step, the person's and each outside change. The undo manager holds what the person did since the last reload. Each handler steps the history, applies the result, hands it to the document and registers the opposite step, marked with its way (`LiveDiagram.stepsBackKey`).
The Edit menu (while the canvas has focus, titled from the history) and the toolbar call `LiveDiagram.undo()` and `redo()`, which are ignored during a drag, an arrow or an in-place text edit, and dimmed in a read-only window. Each goes through the undo manager when its top undo or redo step takes that very step, so the system counts it undone or redone. Otherwise, as after a reload, it steps the history itself and registers the opposite step: an edit by the person, autosaved. A commit takes the window's forward steps off the undo manager. Typing in place keeps its own undo; the finished text is one step.

## Loading and reloading

The system hands the window a new document object after another app's save, on Revert, and on Restore. The window's `LiveDiagram` survives, and the undo manager is the same object. Rename and Move To keep the same document and restart nothing. `LiveDiagram.load` tells the cases apart by the undo manager:

| What arrives | What happens |
|---|---|
| The window's first document, or a new undo manager | A fresh start: history emptied, nothing registered. |
| A new document object with the same undo manager | A reload, below. |
| The same document object | Only whether the window may change it. |

A reload keeps the Undo list:

- A diagram unlike the one shown is recorded as one step named Outside Change (before: what the window showed; after: the new diagram). An equal one adds nothing.
- The window takes its own steps off the undo manager, which they no longer fit, and registers nothing: a registered step is an edit to the system, and the file already holds what the window shows. No "Edited", no save.
- The redo side is dropped.

Zoom and scroll stay. A gesture under way goes on with the new diagram: `CanvasSession.follow` drops what refers to a missing item.

## What the system provides

Autosave a short while after an edit and at once on close or quit; "Edited" until Cmd-S; Rename, Move To, Duplicate, Revert To, Browse All Versions with Restore; Save As for a new diagram.

## Changes from outside

- Another app saves the file with file coordination: the window reloads as above. Cmd-Z takes the Outside Change back, then the person's own steps.
- An unsaved edit gives way to the other app's version with no alert; the system first keeps it as a version, for Browse All Versions.
- The agent's tool updates the file in one coordination whose write is for merging, so the system saves an unsaved edit before the tool reads; that edit stays its own step. An edit made between that save and the reload is replaced, and stays reachable as the state before the Outside Change step. See [agent-tool.md](agent-tool.md).
- A tool that writes without file coordination goes unnoticed. The next autosave raises the system's "changed by another application" alert, and Save Anyway keeps the edit.

## Rules

- Only `DiagramDocument` reads or writes the file.
- Commit every edit and register its undo step inside the user event that made it, with no `Task` or `await` between. The system counts an edit only when undo is registered inside a user event.
- One commit, undo or redo is one undo step, named through `setActionName`. A reload registers nothing. No undo grouping calls or `updateChangeCount` in production code.

## How it is tested

`AppUITests` covers the document, commits, undo, redo and reloading (`LiveDiagram+*Tests`). `LiveDiagram+ReloadChangeCountTests` puts a real `NSDocument` over the undo manager: a reload is never counted, and the document is edited exactly when the window differs from the file. Tests use `StepUndoManager`, since a plain `UndoManager` merges a test's commits into one step. Autosave, the title bar, versions and outside saves are checked by hand in the real app.

## Known limits

- Undo from the Edit menu while the canvas lacks keyboard focus goes straight to the undo manager, skipping `LiveDiagram`'s busy check. After a reload it holds only what the person did since: it cannot take back an outside change, and after the person's own undo its Undo brings that step back.
- An edit that arrives without a user event, such as an agent's, is not counted by the system; it arrives as a reload instead.
- An outside change is one step for the whole diagram: the window cannot know which edits made it.
- A reload's wrapper read has come back empty while a view swapped its content tree (the Agents popover becoming a scroll view): an alert, then the next reload catches up. Views live during reloads keep one tree.
