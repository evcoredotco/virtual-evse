# ADR 0008: Integration with Octane

- **Status:** Accepted
- **Date:** 2026-12-02

## Context

Octane runs `.story` test cases against a CSMS. Today it plays the station and
scripts every OCPP frame. The goal is that test cases stay in Octane and that
virtual-evse executes the charger logic.

Octane uses the Apache License 2.0. virtual-evse uses the AGPL
([ADR 0001](0001-licence.md)). If Octane imported virtual-evse Go packages,
the combined Octane binary would fall under the AGPL.

## Decision

- Test cases stay in Octane as `.story` files. virtual-evse has no scenario
  format of its own.
- virtual-evse holds the EVerest runtime and the station API. The `vevse`
  service serves the API over gRPC. The `.proto` file is the contract.
- Octane has its own Apache-2.0 gRPC client, generated from the `.proto`
  file. It never imports virtual-evse Go packages.
- Octane gets a station backend switch per story (`scripted` or
  `virtual-evse`) and a set of behaviour keywords that call the station API.
- Behaviour keywords use the same words for every OCPP version, because
  physical events (plug in, present a token) do not depend on the version.
  Assertions on frames stay version-specific.

## Consequences

- The Octane binary stays Apache-2.0 and does not need Docker for the wire
  tier.
- The `.proto` file is published under a permissive licence (Apache-2.0), so
  Octane can generate its client from it. This is the only file in the
  repository with that licence, and it carries its own SPDX header.
- Changes in Octane (backend switch, client, keywords, stories) are Octane
  pull requests, planned in docs/roadmap.md, phase 5.
- Octane's cache key for a behaviour-tier story must include the EVerest
  version and the image digest.
