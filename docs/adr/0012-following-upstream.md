# ADR 0012: Following EVerest releases

- **Status:** Accepted
- **Date:** 2026-12-02

## Context

everest-core releases use the format `YYYY.MM.patch` (for example
`2026.02.2`, `2026.10.0`). Releases came several times a year in 2025 and
2026. We want new EVerest behaviour in our tests soon after each release.

## Decision

- Pin one EVerest release in one file, `EVEREST_VERSION`.
- A weekly workflow compares the pin with the latest everest-core release tag.
  If a newer one exists, it opens a pull request that bumps the pin, builds the
  image and runs the scenario suite against a reference CSMS.
- docs/upstream.md lists the EVerest facts we rely on. The bump pull request
  checks them again.
- The README keeps a table of virtual-evse versions and the EVerest versions
  they run.

## Consequences

- An EVerest change that breaks us shows up in one pull request, with the
  failing scenarios.
- We do not track EVerest `main`. Only releases count.
