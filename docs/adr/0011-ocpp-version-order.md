# ADR 0011: Order of OCPP versions

- **Status:** Accepted
- **Date:** 2026-12-02

## Context

OCPPmulti supports OCPP 1.6, 2.0.1 and 2.1. Its `Mode` setting takes
`Only1.6`, `Only2`, `Prefer1.6` or `Prefer2`. For 2.x, the device model
setting `InternalCtrlr.SupportedOcppVersions` chooses between 2.0.1 and 2.1.
Octane has OCPP 1.6 keywords today. evcore-ocpp will support all three.

## Decision

Support 1.6 and 2.0.1 from the first release, as both are configuration only.
Add 2.1 after the first Octane behaviour stories pass.

## Consequences

- The renderer needs both config formats from the start: `ocpp-config.json`
  for 1.6 and the device model files for 2.x.
- The first behaviour stories in Octane are for 1.6, because Octane has 1.6
  keywords today.
