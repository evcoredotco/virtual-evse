# ADR 0004: Build our own EVerest image from a release tag

- **Status:** Accepted
- **Date:** 2026-12-02

## Context

The everest-demo project publishes images
(`ghcr.io/everest/everest-demo/manager`, `mqtt-server`, `nodered`). On
2026-12-02 its compose files use tag `2025.10.0-single-phase`, while the
latest everest-core release is `2026.10.0`. The demo image also applies
build-time and run-time patches on top of everest-core.

## Decision

Build our own image from an everest-core release tag, with the upstream build
kit and no patches. Publish it as `ghcr.io/evcoredotco/virtual-evse/everest`
with the EVerest version as its tag. Use the everest-demo image only in the
first spike (roadmap phase 1).

## Consequences

- We control which EVerest version we test, and we can follow releases on the
  day they appear.
- We own a C++ build in CI. It is slow, so we build only when the pin changes
  and cache the image.
- The image contains only what EVerest ships: no Node-RED, no demo patches.
