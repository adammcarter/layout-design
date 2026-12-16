---
name: diagram-request-sequence
description: Use when the person asks what happens when a request comes in, the order of calls between parts, a handshake, a login or payment flow across services, such as "what happens when a request comes in", "walk me through the calls", "draw the sequence" or "who calls whom, in what order". Draws a Mermaid sequenceDiagram card on the canvas.
---

# Request sequence

The calls one request makes, in time order. Read the `diagram` skill first for the loop, ids and the person's edits.

## What to draw

One Mermaid block with `set_mermaid`, source `sequenceDiagram`. Boxes and arrows cannot show order; a sequence card can.

- Start with `%%{init: {"sequence": {"mirrorActors": false}}}%%` so the names are not repeated at the bottom.
- `autonumber`, so the person can talk about step 5.
- `actor` for a person, `participant X as Name` for each part, left to right in the order they first take part. Use the names the system's boxes use.
- `->>` for a call, `-->>` for its answer, `-)` for a message nobody waits for (a queue, an event).
- Name each message as what is sent: `POST /orders`, `Charge card`, `OrderPaid`.
- `alt` / `else` for the outcomes that matter, `opt` for a step that may not happen, `loop` for a retry. One level deep.
- Six participants or fewer, about fifteen messages. Draw one card per path for more.
- Give the block a `title` saying which request it is.

When the person also wants the parts, draw them first as boxes flowing `right`, with `set_diagram`, then add the card: it lands under the row of boxes. Keep both to the same names.

## Do not

- Do not draw the sequence as numbered arrows between boxes; order is lost when the person moves them.
- Do not put architecture in the card; the parts and their links are boxes.
- Do not show every log line or getter; show what crosses a boundary.

## Worked example

Call `set_mermaid` with:

```json
{
  "diagram": "place-order",
  "title": "Placing an order"
}
```

and `source` set to this text:

```mermaid
%%{init: {"sequence": {"mirrorActors": false}}}%%
sequenceDiagram
  autonumber
  actor Shopper
  participant Web as Web app
  participant API as Orders API
  participant Pay as Payments
  participant DB as Orders DB
  participant Q as Events queue
  Shopper->>Web: Press "Pay"
  Web->>API: POST /orders
  API->>DB: Insert order (pending)
  API->>Pay: Charge card
  alt card accepted
    Pay-->>API: Charge id
    API->>DB: Mark order paid
    API-)Q: OrderPaid
    API-->>Web: 201 Created
    Web-->>Shopper: Show receipt
  else card declined
    Pay-->>API: Declined
    API-->>Web: 402 Payment required
    Web-->>Shopper: Ask for another card
  end
```

## The check

The answer to `set_mermaid` says Mermaid drew it, with its size, or gives Mermaid's message to fix. Then call `get_picture` with `focus` set to the block's id and look for:

- the participants in the order the request travels, so most arrows go right then come back;
- message words that fit on their arrows;
- the `alt` branches each ending with an answer to the caller.

Then tell the person.
