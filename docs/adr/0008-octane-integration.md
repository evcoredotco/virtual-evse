# ADR 0008: Integration with Octane

- **Status:** Accepted
- **Date:** 2026-12-02

## Context

Octane runs `.story` test cases against a CSMS. Today it plays the station and
scripts every OCPP frame. The goal is that test cases stay in Octane and that
virtual-evse executes the charger logic.

## Decision

- Test cases stay in Octane as `.story` files. virtual-evse has no scenario
  format of its own.
- virtual-evse holds the EVerest runtime and the Go station API. Octane
  imports the package. Nothing of Octane moves here.
- Octane gets a station backend switch per story (`scripted` or
  `virtual-evse`) and a set of behaviour keywords that call the station API.
- Behaviour keywords use the same words for every OCPP version, because
  physical events (plug in, present a token) do not depend on the version.
  Assertions on frames stay version-specific.

## Consequences

- The Octane binary does not need Docker for the wire tier.
- Changes in Octane (backend switch, keywords, stories) are Octane pull
  requests, planned in docs/roadmap.md, phase 5.
- Octane's cache key for a behaviour-tier story must include the EVerest
  version and the image digest.
