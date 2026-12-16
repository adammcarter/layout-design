---
name: diagram-data-model
description: Use when the person asks about the data model, the tables, the schema, the entities and how they relate, such as "draw the data model", "what tables are there", "show the schema" or "how do orders relate to customers". Draws a Mermaid erDiagram card with keys and cardinality.
---

# Data model

Entities, their key fields and how they relate. Read the `diagram` skill first for the loop, ids and the person's edits.

## What to draw

One Mermaid block with `set_mermaid`, source `erDiagram`. Use it rather than boxes: boxes cannot show fields, keys or how many of one go with another, and an erDiagram shows all three.

- Read the real schema first: migrations, models, the ORM's types or the database itself.
- One entity per table or record type, in capitals as the code spells it: `ORDER_LINE`.
- Relationships first, then entities. Write the cardinality the schema enforces:
  `||--o{` one to zero or more, `||--|{` one to one or more, `||--o|` one to zero or one.
- Label each relationship with a verb from the left entity: `places`, `contains`, `"ships to"` (quote a label of two or more words).
- Fields as `type name` and `PK`, `FK` or `UK`. Show keys and the two or three fields that say what the entity is; leave the rest out.
- Seven entities or fewer per card. For more, draw one card per area (orders, catalogue, accounts) with a `title` each.

## Do not

- Do not draw tables as boxes and arrows.
- Do not list every column; a card with twenty rows per entity is too big to read.
- Do not draw the services that use the data here; that is another diagram.

## Worked example

Call `set_mermaid` with:

```json
{
  "diagram": "data-model",
  "title": "Shop data model"
}
```

and `source` set to this text:

```mermaid
erDiagram
  CUSTOMER ||--o{ ORDER : places
  CUSTOMER ||--o{ ADDRESS : "ships to"
  ORDER ||--|{ ORDER_LINE : contains
  PRODUCT ||--o{ ORDER_LINE : "appears in"
  CATEGORY ||--o{ PRODUCT : groups
  ORDER ||--o| PAYMENT : "paid by"
  CUSTOMER {
    uuid id PK
    string email UK
    string name
  }
  ADDRESS {
    uuid id PK
    uuid customer_id FK
    string postcode
  }
  ORDER {
    uuid id PK
    uuid customer_id FK
    string status
    timestamp placed_at
  }
  ORDER_LINE {
    uuid order_id PK, FK
    uuid product_id PK, FK
    int quantity
    int unit_price_pence
  }
  PRODUCT {
    uuid id PK
    uuid category_id FK
    string name
    int price_pence
  }
  CATEGORY {
    uuid id PK
    string name
  }
  PAYMENT {
    uuid id PK
    uuid order_id FK
    string provider_ref
    int amount_pence
  }
```

## The check

The answer to `set_mermaid` says Mermaid drew it, with its size, or gives Mermaid's message to fix. Then call `get_picture` with `focus` set to the block's id and look for:

- each relationship's ends: the crow's foot on the many side;
- labels that read as a sentence from one entity to the other;
- a card you can read at the picture's size; split it if not.

Then tell the person.
