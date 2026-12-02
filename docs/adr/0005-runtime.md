# ADR 0005: Runtime: native or Docker

- **Status:** Accepted
- **Date:** 2026-12-02

## Context

Each station needs an EVerest manager and an MQTT broker. Tests must start,
stop, restart and isolate stations, and cut their network. The project owner
wants virtual-evse to run natively and from a container. EVerest itself runs
on Linux only.

## Decision

`vevse` has one runtime interface with two backends:

| Backend | Where | How a station runs |
| --- | --- | --- |
| `docker` (default) | Linux, macOS, Windows with Docker | One container per station from the virtual-evse image ([ADR 0004](0004-everest-image.md)), on its own network, started through the Docker Engine API |
| `process` | Linux with EVerest installed, and inside our image | The EVerest manager and the broker run as child processes |

So "native" means the `vevse` binary runs on the host. On Linux it can also
run EVerest natively with the `process` backend. On macOS and Windows it uses
the `docker` backend.

## Consequences

- Stations do not share state, so tests can run in parallel.
- With the `docker` backend, a test can cut the station network without
  touching other stations. With the `process` backend, the recorder cuts the
  connection instead.
- Octane needs Docker only for the behaviour tier.
- Kubernetes can come later as a third backend.
