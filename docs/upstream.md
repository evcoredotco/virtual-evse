# Following EVerest

Last checked: 2026-12-02, against the everest-core tag `2026.10.0` and `main`
at commit `49d6d6d`.

This page lists the EVerest facts that virtual-evse relies on. The pull request
that bumps the EVerest version checks each row again
([ADR 0012](adr/0012-following-upstream.md)).

## Pinned version

| Item | Value |
| --- | --- |
| everest-core release | `2026.10.0` (to be pinned in `EVEREST_VERSION` in phase 1) |
| Release tag format | `YYYY.MM.patch`, for example `2026.02.2` |
| Recent releases | `2025.9.0`, `2025.10.0`, `2025.12.0`, `2025.12.1`, `2026.02.0`, `2026.02.1`, `2026.02.2`, `2026.10.0` |
| Repository | <https://github.com/EVerest/everest-core> (libocpp and the framework now live in `lib/everest/`) |

## Facts we rely on

| Fact | Where | Checked at |
| --- | --- | --- |
| `OCPPmulti` runs OCPP 1.6, 2.0.1 and 2.1 | `modules/EVSE/OCPPmulti` | `2026.10.0` |
| `Mode` takes `Only1.6`, `Only2`, `Prefer1.6`, `Prefer2`; default `Only2` | `OCPPmulti/manifest.yaml` | `2026.10.0` |
| 2.0.1 or 2.1 is chosen by `InternalCtrlr.SupportedOcppVersions` | `lib/everest/ocpp/config/common/component_config/standardized/InternalCtrlr.json` | `main` |
| 1.6 is configured by the legacy JSON (`ChargePointConfigPath`) or by the device model only | `OCPPmulti/docs/index.rst` | `main` |
| SIL configs exist: `config-sil-ocpp.yaml`, `config-sil-ocpp201.yaml`, `config-sil-ocpp-multi.yaml`, `config-sil-ocpp-API.yaml`, `config-sil-two-evse.yaml` | `config/` | `2026.10.0` |
| Simulators: `YetiSimulator`, `EvManager`, `SlacSimulator`, `IMDSimulator`, `DCSupplySimulator` | `modules/Simulation`, `modules/EV` | `2026.10.0` |
| Car commands include `sleep`, `plugin`, `unplug`, `iec_wait_pwr_ready`, `draw_power_regulated`, `draw_power_fixed`, `pause`, `error_e`, `diode_fail`, `rcd_current`, `iso_*` | `modules/EV/EvManager/main` | `main` |
| Car topics: `everest_external/nodered/{connector_id}/carsim/cmd/enable`, `.../execute_charging_session`, `.../modify_charging_session` | `EvManager/main/car_simulatorImpl.cpp` | `2026.10.0` |
| Versioned API topics start with `everest_api/1/{api_type}/{module_id}/` and use `e2m` / `m2e` | `docs/source/reference/EVerest_API/*.yaml` | `main` |
| API modules used: `auth_token_provider_API`, `generic_error_raiser_API`, `evse_manager_consumer_API`, `ocpp_consumer_API`; later `evse_board_support_API`, `ev_board_support_API`, `powermeter_API` | `modules/API/EVerestAPI` | `2026.10.0` |

## Changes on `main` after `2026.10.0`

These will reach us with the next release:

- The old `OCPP` (1.6) and `OCPP201` modules are removed. `OCPPmulti` is the
  only OCPP module. We use `OCPPmulti` from the start, so this does not
  affect us.
- `ocpp_device_model_API` is added.

## Images

- everest-demo publishes `ghcr.io/everest/everest-demo/manager`,
  `mqtt-server` and `nodered`. On 2026-12-05 the newest tags are
  `2025.10.0-patches` and `2025.10.0-single-phase`: EVerest 2025.10.0 with
  about 14 demo patches, one year behind everest-core (`2026.10.1`). The
  images are multi-arch (`linux/amd64` and `linux/arm64`). The phase 1 spike
  uses `2025.10.0-patches`.
- EVerest publishes no runtime image of everest-core releases. everest-core's
  `applications/utils/docker/everest-docker-image/build.sh` builds one
  locally. everest-ci publishes base images for building EVerest
  (`ghcr.io/everest/everest-ci/build-env-base`, `run-env-base`).
- We build our own image from the release tag
  ([ADR 0004](adr/0004-everest-image.md)).

## Related upstream work

- everest-core has its own OCPP test suite (`job_ocpp-tests.yml`, pytest with
  a CSMS mock). It tests EVerest, not a CSMS, but its scenarios are a useful
  reference for behaviour stories.
- CitrineOS documents a manual test setup with the everest-demo images:
  <https://citrineos.github.io/docs/core-concepts/testing-with-everest.html>.
