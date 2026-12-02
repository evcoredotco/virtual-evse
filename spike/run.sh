#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-only
#
# Phase 1 spike: run EVerest against CitrineOS for one OCPP version and
# record what happens. See docs/roadmap.md, phase 1.
#
# Usage: spike/run.sh <ocpp-version> <citrineos-server-dir> <out-dir>
#   ocpp-version: 1.6, 2.0.1 or 2.1
#
# The script uses the EVerest setup that ships with CitrineOS
# (citrineos-core/Server/everest), which runs the everest-demo image.
# It reports each step; it does not hide a failed step.

set -uo pipefail

VERSION="${1:?ocpp version}"
CSMS_DIR="$(cd "${2:?citrineos-server dir}" && pwd)"
OUT="$(mkdir -p "${3:?out dir}" && cd "$3" && pwd)"
EVEREST_IMAGE_TAG="${EVEREST_IMAGE_TAG:-2025.6.1-dt-esdp}"
TOKEN="${TOKEN:-AABBCC}"
SERVER="$CSMS_DIR/citrineos-core/Server"
SUMMARY="$OUT/summary.md"

step() { echo "| $1 | $2 | $3 |" >>"$SUMMARY"; echo "== $1: $2 ($3)"; }

ocpp_logs() {
	docker compose -p everest -f "$SERVER/everest/docker-compose.yml" exec -T manager \
		sh -c 'cat /tmp/everest_ocpp_logs/*.log 2>/dev/null' || true
}

wait_for() { # pattern timeout-seconds
	local i
	for ((i = 0; i < $2; i += 5)); do
		if ocpp_logs | grep -q -E "$1"; then return 0; fi
		sleep 5
	done
	return 1
}

cat >"$SUMMARY" <<HDR
## OCPP $VERSION

EVerest image: everest-demo \`$EVEREST_IMAGE_TAG\`. CSMS: CitrineOS from
\`$(git -C "$CSMS_DIR" rev-parse --short HEAD)\`, citrineos-core
\`$(git -C "$CSMS_DIR/citrineos-core" rev-parse --short HEAD)\`.

| Step | Result | Detail |
| --- | --- | --- |
HDR

# 1. CitrineOS
if (cd "$SERVER" && docker compose up -d --build --wait --wait-timeout 900); then
	step "Start CitrineOS" pass "docker compose healthy"
else
	step "Start CitrineOS" FAIL "see citrine.log"
fi

# 2. EVerest
if (cd "$SERVER/everest" && OCPP_VERSION="$VERSION" EVEREST_IMAGE_TAG="$EVEREST_IMAGE_TAG" \
	docker compose -p everest up -d --build); then
	step "Start EVerest" pass "manager, mqtt-server, nodered"
else
	step "Start EVerest" FAIL "see manager.log"
fi

# 3. BootNotification
if wait_for 'BootNotification' 300 && wait_for 'Accepted' 60; then
	step "BootNotification" pass "seen with Accepted in the OCPP log"
else
	step "BootNotification" FAIL "not seen within 360 s"
fi

# 4. Physical session: plug in, present a token, charge, unplug.
mqtt() {
	docker compose -p everest -f "$SERVER/everest/docker-compose.yml" exec -T mqtt-server \
		mosquitto_pub -t "$1" -m "$2"
}
mqtt 'everest_external/nodered/1/carsim/cmd/execute_charging_session' \
	'sleep 1;iec_wait_pwr_ready;sleep 1;draw_power_regulated 16,3;sleep 30;unplug' &&
	step "Plug in" sent "car simulator command list on connector 1" ||
	step "Plug in" FAIL "mosquitto_pub failed"
sleep 3
mqtt 'everest_api/dummy_token_provider/cmd/provide' \
	"{\"id_token\":{\"value\":\"$TOKEN\",\"type\":\"ISO14443\"},\"authorization_type\":\"RFID\"}" &&
	step "Present token" sent "$TOKEN" ||
	step "Present token" FAIL "mosquitto_pub failed"

if wait_for 'StartTransaction|TransactionEvent' 120; then
	step "Transaction start" pass "StartTransaction or TransactionEvent seen"
else
	step "Transaction start" FAIL "not seen within 120 s"
fi
if wait_for 'StopTransaction|"eventType":"Ended"|Ended' 120; then
	step "Transaction end" pass "after unplug"
else
	step "Transaction end" FAIL "not seen within 120 s"
fi
if wait_for 'MeterValues|SampledValue|sampledValue' 5; then
	step "Meter values" pass "seen"
else
	step "Meter values" "not seen" ""
fi

# 5. Evidence
ocpp_logs >"$OUT/ocpp.log"
docker compose -p everest -f "$SERVER/everest/docker-compose.yml" cp manager:/tmp/everest_ocpp_logs "$OUT/everest_ocpp_logs" >/dev/null 2>&1 || true
docker compose -p everest -f "$SERVER/everest/docker-compose.yml" logs --no-color manager >"$OUT/manager.log" 2>&1
(cd "$SERVER" && docker compose logs --no-color citrine >"$OUT/citrine.log" 2>&1)
{
	echo
	echo "OCPP actions seen (count):"
	echo
	echo '```text'
	grep -o -E '"(BootNotification|StatusNotification|Heartbeat|Authorize|StartTransaction|StopTransaction|TransactionEvent|MeterValues|NotifyReport|SecurityEventNotification|SetVariables|GetVariables|TriggerMessage)"' "$OUT/ocpp.log" | sort | uniq -c || true
	echo '```'
} >>"$SUMMARY"

cat "$SUMMARY"
! grep -q '| FAIL |' "$SUMMARY"
