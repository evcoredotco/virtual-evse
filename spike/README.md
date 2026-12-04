# Phase 1 spike

Runs EVerest against CitrineOS for one OCPP version and checks, in the
CitrineOS database, that the station booted and completed one charging
session. See [docs/roadmap.md](../docs/roadmap.md), phase 1.

## Run it locally

Needs Docker (Docker Desktop on macOS), git and bash. The EVerest images are
`linux/amd64` (everest-demo publishes no other). On Apple silicon, turn on
"Use Rosetta for x86/amd64 emulation" in Docker Desktop. Our own image will
also be `linux/arm64` ([ADR 0004](../docs/adr/0004-everest-image.md)).
The first run downloads and builds several GB.

```sh
git clone https://github.com/evcoredotco/virtual-evse
cd virtual-evse
git clone --recurse-submodules https://github.com/evcoredotco/CitrineOS-Server csms

spike/run.sh 1.6 csms out/1.6       # or 2.0.1, 2.1
spike/down.sh csms                  # stop everything
```

`spike/run.sh` prints a table of steps (pass or FAIL) and writes the logs to
the output directory. It exits with a non-zero status when a step fails.

While it runs, you can watch:

| What | Where |
| --- | --- |
| EVerest UI (plug in, unplug, pause) | <http://localhost:1880/ui> |
| EVerest OCPP log | <http://localhost:8888> |
| CitrineOS API | <http://localhost:8080/docs> |

The ports 1880, 5432, 5672, 8080 to 8083 and 8888 must be free.

## Run it on GitHub

The `Spike` workflow runs the same script for 1.6, 2.0.1 and 2.1. Start it
from the Actions tab with "Run workflow".

## What the spike sets up in CitrineOS

We do not change CitrineOS code. The spike only adds data and build
settings:

- It builds CitrineOS from its lockfile (`citrineos.override.yml`).
- It registers station `cp001` with two EVSEs and two connectors
  (`provision.sql`), as an operator does.
- It adds the token `AABBCCDD` with status Accepted.

## Known CitrineOS gaps

| Version | Gap | Spike result |
| --- | --- | --- |
| 2.1 | CitrineOS 1.8.4 has no Authorize handler for OCPP 2.1. It answers with the CallError "No handler found for action: Authorize". | Authorize, Transaction start and Transaction end are `blocked`, not `FAIL`. |
