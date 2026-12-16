---
name: diagram-modules
description: Use when the person asks how the modules, packages, targets, libraries or layers of a codebase depend on each other, such as "how do the modules depend on each other", "draw the package graph", "what imports what" or "show the layers". Draws the codebase's areas as boxes, with an arrow from each area to the areas it uses.
---

# Modules and dependencies

A code repo at a glance: its areas and which area uses which. Read the `diagram` skill first for the loop, ids and the person's edits.

## Before drawing

Read the real build files: Package.swift, package.json, go.mod, Cargo.toml, the Xcode project and workspace. Note each module and the modules it depends on directly. Draw what the code says, not what it should say.

## What to draw

- A `component` box per area. An area is a real boundary: a package, an app, a tool, a layer the code names (Core, Platform). Name it as the person would. In `tech`, list the modules inside in a few words ("canvas, AgentCLI, AgentMCP"), or a count ("5 modules") when the list is long.
- A module that only one app or tool uses belongs to that app's or tool's area.
- An `external` box for each outside library or SDK that matters, named as people know it ("Argument Parser"), not by its package id.
- A `plain` arrow from area A to area B when any module in A depends directly on any module in B in the build files. No label. One arrow per pair of areas, however many modules make it.
- Keep a direct arrow even when a longer path also exists: App to Core is real when an App module depends on a Core module.
- A build plugin an area runs counts as a dependency on the area that holds it.
- Direction `down`, the top layer first: apps and tools at the top, the area everything rests on at the bottom.
- Four to eight boxes. Too many: merge areas that sit at the same layer. Too few: split the biggest area along a boundary the code names. In a small repo, one module can be an area when the build file names it as a layer of its own.

## Do not

- Do not draw a box per module, or arrows between modules. Do not draw modules inside groups.
- Do not draw test targets, test support or fakes.
- Do not draw every library the build declares; only outside ones that matter to the picture.
- Do not label arrows. A `depends` arrow needs a label, so use `plain`.

## Rule breaks

Draw an arrow that goes against the layers as the code has it, and pin a note to it: an arrow pointing up, or two areas that use each other ("Core and Files use each other: a cycle").

## One area, module by module

Only when the person asks to look inside one area: a new diagram of that area's modules, with arrows between them and a box for each other area it uses. Never for the whole repo.

## Worked example

layout-design: its three Package.swift files and the app's Xcode project. Call `set_diagram` with:

```json
{
  "diagram": "modules",
  "title": "layout-design areas",
  "direction": "down",
  "nodes": [
    {"id": "app", "kind": "component", "name": "App", "tech": "app, AppUI, CanvasView"},
    {"id": "agent", "kind": "component", "name": "Agent tool", "tech": "canvas, AgentCLI, AgentMCP"},
    {"id": "shared", "kind": "component", "name": "Shared", "tech": "render, files, presence"},
    {"id": "core", "kind": "component", "name": "Core", "tech": "5 modules"},
    {"id": "mcp-sdk", "kind": "external", "name": "MCP Swift SDK"},
    {"id": "argparser", "kind": "external", "name": "Argument Parser"}
  ],
  "edges": [
    {"from": "app", "to": "shared", "kind": "plain"},
    {"from": "app", "to": "core", "kind": "plain"},
    {"from": "agent", "to": "shared", "kind": "plain"},
    {"from": "agent", "to": "core", "kind": "plain"},
    {"from": "agent", "to": "mcp-sdk", "kind": "plain"},
    {"from": "agent", "to": "argparser", "kind": "plain"},
    {"from": "shared", "to": "core", "kind": "plain"}
  ],
  "notes": []
}
```

Core and Shared live in one package, but Core is a layer of its own: its modules use only each other.

## The check

Call `get_picture` and look for:

- four to eight boxes, each one area, read at a glance;
- every arrow pointing down, except one a note names;
- no arrow you cannot trace to a line in a build file.

Then tell the person, naming anything that breaks the layers.
