# ADR 0005: One container group per station on Docker

- **Status:** Accepted
- **Date:** 2026-12-02

## Context

Each station needs an EVerest manager and an MQTT broker. Tests must start,
stop, restart and isolate stations, and cut their network.

## Decision

Run each station as its own container group (manager and broker) through the
Docker Engine API. The group has its own network, so a test can cut the
station uplink without touching other stations.

## Consequences

- Stations do not share state, so tests can run in parallel.
- A test machine needs Docker. Octane runs without Docker in the wire tier;
  only the behaviour tier needs it.
- Kubernetes or bare processes can come later behind the same runtime
  interface.
