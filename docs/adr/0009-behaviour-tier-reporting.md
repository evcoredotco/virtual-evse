# ADR 0009: Behaviour-tier results are reported apart

- **Status:** Accepted
- **Date:** 2026-12-02

## Context

In the wire tier, Octane controls the station, so a failure points to the
CSMS. In the behaviour tier, EVerest controls the station, so a failure can
come from EVerest, from virtual-evse or from the CSMS.

## Decision

Report behaviour-tier results as a separate tier. They do not count towards
Octane's wire conformance claim. Each failure names which side broke which
rule, with the spec reference. When the spec is silent, EVerest behaviour is
the reference, but never a conformance claim.

## Consequences

- The wire conformance claim stays clean.
- A failure caused by EVerest leads to an upstream report, not a CSMS finding.
