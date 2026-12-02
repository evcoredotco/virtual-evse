# ADR 0007: OCPP recorder outside EVerest

- **Status:** Accepted
- **Date:** 2026-12-02

## Context

Octane asserts on OCPP frames. We can get the frames from EVerest logs or from
the wire.

## Decision

Put a WebSocket proxy between the station and the CSMS. It forwards the
subprotocol and the frames unchanged, records each frame with a time stamp and
direction, and can delay or drop frames on request. It reuses Octane's
transport and wire packages where they fit.

## Consequences

- One recorder works for every OCPP version and does not depend on the EVerest
  log format.
- For security profiles 2 and 3 the proxy ends TLS on both sides. The station
  must trust the proxy CA, and the CSMS must accept the proxy client
  certificate. The renderer sets this up.
- The CSMS sees the proxy address, not the container address.
