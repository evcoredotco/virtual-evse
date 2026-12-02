#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-only
#
# Stop the spike containers (EVerest and CitrineOS) and delete their volumes.
# Usage: spike/down.sh <citrineos-server-dir>
set -uo pipefail
SERVER="$(cd "${1:?citrineos-server dir}" && pwd)/citrineos-core/Server"
HERE="$(cd "$(dirname "$0")" && pwd)"
docker compose -p everest -f "$SERVER/everest/docker-compose.yml" down -v
docker compose -f "$SERVER/docker-compose.yml" -f "$HERE/citrineos.override.yml" down -v
