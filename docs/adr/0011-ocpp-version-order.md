# ADR 0011: OCPP 1.6, 2.0.1 and 2.1 from the start

- **Status:** Accepted
- **Date:** 2026-12-02

## Context

OCPPmulti supports OCPP 1.6, 2.0.1 and 2.1. Its `Mode` setting takes
`Only1.6`, `Only2`, `Prefer1.6` or `Prefer2`. For 2.x, the device model
setting `InternalCtrlr.SupportedOcppVersions` chooses between 2.0.1 and 2.1.
evcore-ocpp will support all three versions.

## Decision

Support OCPP 1.6, 2.0.1 and 2.1 from phase 1. Each station profile names one
version.

## Consequences

- The renderer handles the 1.6 settings and the device model for 2.x from the
  start.
- The phase 1 spike runs all three versions against CitrineOS. If the pinned
  CitrineOS release does not accept 2.1, the spike records that and uses
  another 2.1 CSMS for that version.
- Octane has OCPP 1.6 keywords today, so the first behaviour stories are for
  1.6. Stories for 2.0.1 and 2.1 follow when Octane has keywords for them.
