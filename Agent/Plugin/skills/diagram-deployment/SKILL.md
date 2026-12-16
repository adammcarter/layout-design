---
name: diagram-deployment
description: Use when the person asks where the system runs, how it is deployed or hosted, its environments, regions, clusters or servers, such as "where does it run", "draw the deployment", "what is in production" or "which cloud services do we use". Draws services, datastores, queues and outside systems inside groups for regions and hosts, with labelled sync, async and data arrows.
---

# Deployment

Where each running part lives and what travels between them. Read the `diagram` skill first for the loop, ids and the person's edits.

## Before drawing

Read the infrastructure first: Terraform, Kubernetes manifests, docker-compose, the CI deploy job. Draw one environment per diagram, usually production.

## What to draw

- A `group` per place things run, nested outside in: cloud account or region, then cluster or host. Name it as the provider does: "AWS eu-west-2", "EKS cluster".
- Inside them: `service` for each running program, `datastore` for each database or bucket, `queue` for each queue or topic. The product goes in `tech`: "RDS Postgres", "SQS".
- Outside every group: the `person` and `client` at the top, `external` for each outside service (payments, email, identity).
- Arrows from the caller, labelled with what flows:
  - `sync` for a call that waits, with the protocol in `tech` ("HTTPS", "gRPC");
  - `async` for a message or event, labelled with its name;
  - `data` for reading and writing a store.
- Direction `down`: people at the top, outside services at the bottom.
- A note pinned to a store or service for what a person must know: replicas, backups, a single point of failure.

## Do not

- Do not group by team or by code module; a group here is a place that runs things.
- Do not draw a box per replica or pod; say "3 replicas" in a note.
- Do not use `right` for a nested deployment; it comes out too wide to read whole.

## Worked example

Call `set_diagram` with:

```json
{
  "diagram": "production",
  "title": "Shop in production",
  "direction": "down",
  "nodes": [
    {"id": "shopper", "kind": "person", "name": "Shopper"},
    {"id": "browser", "kind": "client", "name": "Web app", "tech": "React"},
    {"id": "region", "kind": "group", "name": "AWS eu-west-2"},
    {"id": "cluster", "kind": "group", "name": "EKS cluster", "parent": "region"},
    {"id": "api", "kind": "service", "name": "Orders API", "tech": "Swift, Vapor", "parent": "cluster"},
    {"id": "worker", "kind": "service", "name": "Email worker", "tech": "Swift", "parent": "cluster"},
    {"id": "db", "kind": "datastore", "name": "Orders DB", "tech": "RDS Postgres", "parent": "region"},
    {"id": "queue", "kind": "queue", "name": "Order events", "tech": "SQS", "parent": "region"},
    {"id": "stripe", "kind": "external", "name": "Stripe"},
    {"id": "email", "kind": "external", "name": "Postmark"}
  ],
  "edges": [
    {"from": "shopper", "to": "browser", "kind": "sync", "label": "shops"},
    {"from": "browser", "to": "api", "kind": "sync", "label": "places orders", "tech": "HTTPS"},
    {"from": "api", "to": "db", "kind": "data", "label": "reads and writes orders"},
    {"from": "api", "to": "stripe", "kind": "sync", "label": "charges cards", "tech": "HTTPS"},
    {"from": "api", "to": "queue", "kind": "async", "label": "OrderPaid"},
    {"from": "queue", "to": "worker", "kind": "async", "label": "OrderPaid"},
    {"from": "worker", "to": "email", "kind": "sync", "label": "sends receipt", "tech": "HTTPS"}
  ],
  "notes": [
    {"about": "db", "text": "Multi-AZ; nightly snapshot kept 30 days."}
  ]
}
```

## The check

Call `get_picture` and look for:

- each box in the group where it really runs, and nothing outside that should be in;
- every arrow labelled, with async arrows to and from each queue;
- labels that sit clear of boxes and of each other.

Then tell the person.
