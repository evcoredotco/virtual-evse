# ADR 0001: Licence

- **Status:** Accepted
- **Date:** 2026-12-02

## Context

virtual-evse runs EVerest and works next to Octane. EVerest and Octane both
use the Apache License 2.0.

## Decision

Use the Apache License 2.0.

## Consequences

- The licence matches EVerest and Octane, so code and configuration can move
  between the projects without a licence review.
- Templates copied from the upstream EVerest configuration files keep their
  origin note.
