# ADR 0002: Run upstream EVerest unchanged

- **Status:** Accepted
- **Date:** 2026-12-02

## Context

We want a station that behaves like a real EVerest charger and that follows
EVerest updates. There are three ways to use EVerest:

1. Bind to it in process, from Go or Rust.
2. Write our own EVerest modules and build them with everest-core.
3. Run the upstream stack as it is, and control it from outside.

EVerest is a process tree of C++ modules that talk over MQTT. It is not a
library with a stable C API. Options 1 and 2 tie us to its internal framework,
so every upgrade costs a rebuild and a port.

## Decision

Run upstream EVerest releases without patches. Our only contract with EVerest
is:

- its configuration files (manager YAML, `ocpp-config.json`, device model
  files), and
- its MQTT interfaces: the versioned EVerest API (`everest_api/1/...`) first,
  other topics only where the API has no equivalent.

## Consequences

- An EVerest upgrade changes a version pin, and sometimes a template or a
  topic name. It does not change Go code that is linked to EVerest.
- We cannot fix an EVerest bug locally. We report it upstream and wait, or we
  skip the affected scenario.
- If we ever need a native module, EVerest supports modules in Rust. That
  needs a new ADR.
