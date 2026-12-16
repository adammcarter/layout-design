---
name: diagram
description: Use when the person asks to draw, sketch, map or talk through a system's architecture, layout, data flow or design; before explaining a structure of three or more parts and how they connect; or when they mention the canvas or an existing diagram. Carries when to draw, the working loop, how to draw a readable diagram, and how to share one with a person who edits it in the Mac app.
---

# Diagram

A diagram is a `.diagram` file in the project's `diagrams/` folder. You change it with the canvas tools. The person sees it, and edits it by hand, in the Layout Design Mac app. The file is the only thing you share: there is no page and no server.

## Recipes

For these kinds of diagram, load the recipe skill as well:

- `diagram-process-flow`: a process, workflow or flow chart with decisions.
- `diagram-modules`: a code repo's areas (packages, layers, apps, tools) and which uses which.
- `diagram-request-sequence`: the calls a request makes, in order.
- `diagram-data-model`: tables, entities and how they relate.
- `diagram-deployment`: where the system runs.

## When to draw

Draw when a structure has three or more parts and how they connect matters: an architecture, a data flow, a layout, a before and after. Do not draw a list, a single step or something one sentence says.

## The loop

1. `open_diagram` with a short name such as `checkout-flow`. It makes the file when it is new and shows it to the person in the app, behind what they are doing.
2. Draft the whole thing in one `set_diagram` call: title, direction, every box, every arrow, every note.
3. After that, change it with the small tools: `add_nodes`, `update_node`, `add_edges`, `update_edge`, `add_note`, `remove_items`. They keep everything else, including where the person put things.
4. Look at it with `get_picture` after a large draft and before you tell the person it is ready. Read ids and words with `get_diagram`, not from the picture.

## Mermaid blocks

Some things boxes and arrows cannot say: a sequence of calls, a state machine, a data model. For those, add a Mermaid block with `set_mermaid`.

- Send Mermaid text as `source`: `sequenceDiagram`, `stateDiagram-v2` or `erDiagram` and its lines. Give it a `title`.
- Never draw architecture in Mermaid. The parts of a system and how they connect are boxes and arrows.
- A block is one card beside the boxes. No arrow joins it and no note pins to it.
- Mermaid draws the text before anything is written. When it cannot, the call is refused with Mermaid's own message: fix the text and send it again.
- To change a block, send `set_mermaid` again with its `id`. Its place stays. Remove it with `remove_items`.
- Look at the drawn block with `get_picture`, focused on its id.

## The person edits too

- A write's answer tells you when the person changed the diagram since you last looked, and what. Their edits can also arrive with their next message.
- Each edit is told once. Do not list their edits back to them. Act on one only when it answers a question or changes your work.
- `set_diagram` is refused while they have edits you have not seen. Call `get_changes`, then decide whether a rewrite is still right. Prefer the small tools once a person has arranged things.
- Never send positions or sizes. The app places new boxes and blocks beside what is drawn, and nothing already drawn moves.

## A readable diagram

- Five to twelve boxes. Split a bigger system into a diagram per level.
- Name a box for what it is, in the person's words. Put the technology in `tech`, not in the name.
- Use a group for a real boundary: a service, a team, a network. Do not group for tidiness.
- Every arrow but a plain one has a label that says what flows or why, as a verb phrase: "places order", "reads stock".
- Pick the direction the flow reads in: `down` for layers, `right` for a pipeline.
- Mark a proposed change with a status of `new`, `changed` or `removed`. Leave status out of a plain drawing.
- Put an open question in a note pinned to the box or arrow it is about, not in the chat.

## Kinds

Boxes: `person`, `client`, `service`, `datastore`, `queue`, `external`, `component`, `group`. Plain shapes for a flow chart or a callout: `rectangle`, `rounded`, `ellipse`, `diamond`, `text`. Arrows: `sync` (a call that waits), `async` (a message that does not), `data` (data flowing or stored), `depends`, `plain`.
