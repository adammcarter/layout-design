---
name: diagram-process-flow
description: Use when the person asks to draw a process, a workflow, a flow chart, the steps of a job or the decisions in it, such as "draw the process", "what happens step by step", "map the approval flow" or "where does it branch". Draws a flow chart on the canvas with start and end, steps, decisions labelled yes and no, flowing down.
---

# Process flow

A flow chart of steps and decisions. Read the `diagram` skill first for the loop, ids and the person's edits.

## What to draw

- Plain shapes, not typed boxes: a process says what happens, not what runs it.
  - `ellipse` for the start and each end. Colour the start `green`; an end that fails `red`, one that succeeds `gray`.
  - `rectangle` for a step. Name it as an action: "Find the order", not "Order lookup".
  - `diamond` for a decision. Name it as a short question ending in "?".
- `plain` arrows only. Every arrow out of a diamond has a label: `yes` and `no`, or the few answers there are. Other arrows have none.
- Direction `down`. Use `right` only for a short line of steps with no decisions.
- One start. Every path ends at an end shape; no step is left hanging.
- Five to twelve shapes. Fold a run of small steps into one, or split a long process into one diagram per stage.
- A lane per team or system only when who does a step matters: a `group` per actor, each step's `parent` set to it.
- A note pinned to a step for a rule or a time limit that the name cannot hold.

## Do not

- Do not use `service`, `datastore` or other typed kinds here; that is architecture.
- Do not label plain arrows between steps, or draw a decision with one way out.
- Do not loop back more than once; a retry is a note on the step.

## Worked example

Call `set_diagram` with:

```json
{
  "diagram": "refund-flow",
  "title": "Refund request",
  "direction": "down",
  "nodes": [
    {"id": "start", "kind": "ellipse", "name": "Refund requested", "color": "green"},
    {"id": "check-order", "kind": "rectangle", "name": "Find the order"},
    {"id": "in-window", "kind": "diamond", "name": "Within 30 days?"},
    {"id": "over-limit", "kind": "diamond", "name": "Over £200?"},
    {"id": "manager", "kind": "rectangle", "name": "Manager approves"},
    {"id": "refund", "kind": "rectangle", "name": "Refund to card"},
    {"id": "decline", "kind": "rectangle", "name": "Send decline email"},
    {"id": "end", "kind": "ellipse", "name": "Done", "color": "gray"}
  ],
  "edges": [
    {"from": "start", "to": "check-order", "kind": "plain"},
    {"from": "check-order", "to": "in-window", "kind": "plain"},
    {"from": "in-window", "to": "over-limit", "kind": "plain", "label": "yes"},
    {"from": "in-window", "to": "decline", "kind": "plain", "label": "no"},
    {"from": "over-limit", "to": "manager", "kind": "plain", "label": "yes"},
    {"from": "over-limit", "to": "refund", "kind": "plain", "label": "no"},
    {"from": "manager", "to": "refund", "kind": "plain"},
    {"from": "refund", "to": "end", "kind": "plain"},
    {"from": "decline", "to": "end", "kind": "plain"}
  ],
  "notes": []
}
```

## The check

Call `get_picture` and look for:

- every decision with each way out labelled and none crossing another;
- one path from the start down to each end, read top to bottom;
- no shape off on its own and no arrow running back up past several steps.

Fix by renaming, merging steps or splitting the diagram, never by sending places. Then tell the person.
