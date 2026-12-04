#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-only
#
# Phase 1 spike: run EVerest against CitrineOS for one OCPP version and
# record what happens. See docs/roadmap.md, phase 1.
#
# Usage: spike/run.sh <ocpp-version> <citrineos-server-dir> <out-dir>
#   ocpp-version: 1.6, 2.0.1 or 2.1
#
# Each run first stops earlier containers and deletes CitrineOS data under
# <citrineos-server-dir>/citrineos-core/Server/data. Stop with:
#   spike/down.sh <citrineos-server-dir>
#
# The script uses the EVerest setup that ships with CitrineOS
# (citrineos-core/Server/everest), which runs the everest-demo image.
# It reports each step; it does not hide a failed step.

set -uo pipefail

VERSION="${1:?ocpp version}"
CSMS_DIR="$(cd "${2:?citrineos-server dir}" && pwd)"
OUT="$(mkdir -p "${3:?out dir}" && cd "$3" && pwd)"
EVEREST_IMAGE_TAG="${EVEREST_IMAGE_TAG:-2025.6.1-dt-esdp}"
# A 4-byte ISO 14443 UID as 8 hex digits. OCPP 2.x IdTokenEnumType ISO14443
# is a 4 or 7 byte UID, and CitrineOS rejects other lengths for 2.x.
TOKEN="${TOKEN:-AABBCCDD}"
SERVER="$CSMS_DIR/citrineos-core/Server"
SUMMARY="$OUT/summary.md"

step() { echo "| $1 | $2 | $3 |" >>"$SUMMARY"; echo "== $1: $2 ($3)"; }

ocpp_logs() {
	"${EVEREST_COMPOSE[@]}" exec -T manager \
		sh -c 'cat /tmp/everest_ocpp_logs/*.log 2>/dev/null' || true
}

cat >"$SUMMARY" <<HDR
## OCPP $VERSION

EVerest image: everest-demo \`$EVEREST_IMAGE_TAG\`. CSMS: CitrineOS from
\`$(git -C "$CSMS_DIR" rev-parse --short HEAD)\`, citrineos-core
\`$(git -C "$CSMS_DIR/citrineos-core" rev-parse --short HEAD)\`.

| Step | Result | Detail |
| --- | --- | --- |
HDR

HERE="$(cd "$(dirname "$0")" && pwd)"
export SPIKE_DIR="$HERE" EVEREST_IMAGE_TAG
EVEREST_COMPOSE=(docker compose -p everest -f "$SERVER/everest/docker-compose.yml" -f "$HERE/everest.override.yml")
CSMS_COMPOSE=(docker compose -f "$SERVER/docker-compose.yml" -f "$HERE/citrineos.override.yml")
case "$VERSION" in
1.6) PROTOCOL=ocpp1.6 ;;
2.0.1) PROTOCOL=ocpp2.0.1 ;;
2.1) PROTOCOL=ocpp2.1 ;;
*) echo "unknown version $VERSION" >&2; exit 2 ;;
esac

# sql runs a query in the CitrineOS database. CitrineOS stores every OCPP
# message in the table "OCPPMessages", so the checks read the CSMS side.
# The EVerest OCPP logs are kept as evidence only: the everest-demo image
# ships old log files, so they cannot prove what happened in this run.
sql() {
	"${CSMS_COMPOSE[@]}" exec -T ocpp-db \
		psql -U citrine -d citrine -t -A -c "$1" 2>/dev/null | tr -d '[:space:]'
}

# count_req ACTION [EXTRA-SQL]: requests from the station with this protocol.
count_req() {
	sql "SELECT count(*) FROM \"OCPPMessages\" WHERE origin='cs' AND protocol='$PROTOCOL' AND action='$1' ${2:-}"
}

wait_sql() { # query timeout-seconds: wait until the query returns > 0
	local i n
	for ((i = 0; i < $2; i += 5)); do
		n="$(sql "$1")"
		if [ "${n:-0}" -gt 0 ] 2>/dev/null; then return 0; fi
		sleep 5
	done
	return 1
}

# 0. Start from a clean state, so earlier runs do not count. CitrineOS keeps
# its database in bind mounts under Server/data.
"${EVEREST_COMPOSE[@]}" down -v >/dev/null 2>&1 || true
"${CSMS_COMPOSE[@]}" down -v >/dev/null 2>&1 || true
rm -rf "$SERVER/data"

# 1. CitrineOS. The build reads the lockfile under a name that CitrineOS's
# .dockerignore does not exclude (see citrineos.override.yml).
cp "$SERVER/../package-lock.json" "$SERVER/../spike.package-lock.json"
if "${CSMS_COMPOSE[@]}" up -d --build --wait --wait-timeout 900; then
	step "Start CitrineOS" pass "docker compose healthy"
else
	step "Start CitrineOS" FAIL "see citrineos.log"
fi

# Register the station, its EVSEs and connectors in CitrineOS before it
# connects (see provision.sql).
if "${CSMS_COMPOSE[@]}" exec -T ocpp-db psql -U citrine -d citrine <"$HERE/provision.sql" >"$OUT/provision.txt" 2>&1 &&
	[ "$(sql "SELECT count(*) FROM \"Connectors\" WHERE \"stationId\" = 'cp001'")" -ge 2 ] 2>/dev/null; then
	step "Register station in CitrineOS" pass "cp001, 2 EVSEs, 2 connectors"
else
	step "Register station in CitrineOS" FAIL "see provision.txt"
fi
cat "$OUT/provision.txt"

# 2. EVerest
if OCPP_VERSION="$VERSION" "${EVEREST_COMPOSE[@]}" up -d --build; then
	step "Start EVerest" pass "manager, mqtt-server, nodered"
else
	step "Start EVerest" FAIL "see manager.log"
fi

# 3. BootNotification, accepted by the CSMS, with the expected protocol
# Read the CitrineOS response only: CitrineOS 1.8.4 sometimes does not store
# the first request of a new connection (seen 2026-12-02 with 2.1), but it
# stores its response.
BOOT_ACCEPTED="SELECT count(*) FROM \"OCPPMessages\"
  WHERE origin = 'csms' AND action = 'BootNotification' AND protocol = '$PROTOCOL'
  AND message->>0 = '3' AND message->2->>'status' = 'Accepted'"
if wait_sql "$BOOT_ACCEPTED" 300; then
	step "BootNotification" pass "Accepted by CitrineOS, protocol $PROTOCOL"
else
	step "BootNotification" FAIL "no accepted $PROTOCOL BootNotification in CitrineOS within 300 s"
fi

# 4. Register the token in CitrineOS, so that Authorize returns Accepted.
# CitrineOS answers Invalid for an idTag it does not know (EVDriver module,
# Authorize handler). The row uses the default tenant (DEFAULT_TENANT_ID 1).
ADD_TOKEN="INSERT INTO \"Authorizations\" (\"idToken\", \"idTokenType\", status, \"tenantId\", \"createdAt\", \"updatedAt\")
  VALUES ('$TOKEN', 'ISO14443', 'Accepted', 1, now(), now()) ON CONFLICT DO NOTHING"
if "${CSMS_COMPOSE[@]}" exec -T ocpp-db psql -U citrine -d citrine -v ON_ERROR_STOP=1 -c "$ADD_TOKEN" >"$OUT/add-token.txt" 2>&1 &&
	[ "$(sql "SELECT count(*) FROM \"Authorizations\" WHERE \"idToken\"='$TOKEN' AND status='Accepted'")" -gt 0 ] 2>/dev/null; then
	step "Add token to CitrineOS" pass "$TOKEN, Accepted"
else
	step "Add token to CitrineOS" FAIL "see add-token.txt"
fi
cat "$OUT/add-token.txt"

# 5. Physical session: plug in, present a token, charge, unplug.
mqtt() {
	"${EVEREST_COMPOSE[@]}" exec -T mqtt-server \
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

if [ "$VERSION" = "1.6" ]; then
	START_Q="SELECT count(*) FROM \"OCPPMessages\" q JOIN \"OCPPMessages\" r
  ON r.\"correlationId\" = q.\"correlationId\" AND r.origin = 'csms'
  WHERE q.origin = 'cs' AND q.protocol = '$PROTOCOL' AND q.action = 'StartTransaction'
  AND r.message->>0 = '3' AND r.message->2->'idTagInfo'->>'status' = 'Accepted'"
	END_Q="SELECT count(*) FROM \"OCPPMessages\" WHERE origin='cs' AND protocol='$PROTOCOL' AND action='StopTransaction'"
	METER_Q="SELECT count(*) FROM \"OCPPMessages\" WHERE origin='cs' AND protocol='$PROTOCOL' AND action='MeterValues'"
else
	START_Q="SELECT count(*) FROM \"OCPPMessages\" q JOIN \"OCPPMessages\" r
  ON r.\"correlationId\" = q.\"correlationId\" AND r.origin = 'csms'
  WHERE q.origin = 'cs' AND q.protocol = '$PROTOCOL' AND q.action = 'TransactionEvent'
  AND q.message->3->>'eventType' = 'Started' AND r.message->>0 = '3'"
	END_Q="SELECT count(*) FROM \"OCPPMessages\" WHERE origin='cs' AND protocol='$PROTOCOL' AND action='TransactionEvent' AND message::text LIKE '%Ended%'"
	METER_Q="SELECT count(*) FROM \"OCPPMessages\" WHERE origin='cs' AND protocol='$PROTOCOL' AND message::text LIKE '%sampledValue%'"
fi
AUTH_ACCEPTED="SELECT count(*) FROM \"OCPPMessages\" q JOIN \"OCPPMessages\" r
  ON r.\"correlationId\" = q.\"correlationId\" AND r.origin = 'csms'
  WHERE q.origin = 'cs' AND q.action = 'Authorize' AND q.protocol = '$PROTOCOL'
  AND r.message::text LIKE '%Accepted%'"
# Known CSMS gap: CitrineOS 1.8.4 has no Authorize handler for OCPP 2.1 and
# answers with a CallError. We do not change CitrineOS code, so the spike
# reports these steps as "blocked" (not FAIL) while that answer is seen.
# When CitrineOS adds the handler, the steps run as usual.
AUTH_NO_HANDLER="SELECT count(*) FROM \"OCPPMessages\"
  WHERE origin = 'csms' AND action = 'Authorize' AND protocol = '$PROTOCOL'
  AND message::text LIKE '%No handler found for action: Authorize%'"
BLOCKED=""
if wait_sql "$AUTH_ACCEPTED" 60; then
	step "Authorize" pass "Accepted by CitrineOS"
elif [ "$(sql "$AUTH_NO_HANDLER")" -gt 0 ] 2>/dev/null; then
	BLOCKED="CitrineOS has no $PROTOCOL Authorize handler"
	step "Authorize" blocked "$BLOCKED (CallError)"
else
	step "Authorize" FAIL "no accepted Authorize within 60 s"
fi
if [ -n "$BLOCKED" ]; then
	step "Transaction start" blocked "$BLOCKED"
	step "Transaction end" blocked "$BLOCKED"
else
	if wait_sql "$START_Q" 120; then
		step "Transaction start" pass "accepted by CitrineOS"
	else
		step "Transaction start" FAIL "not accepted by CitrineOS within 120 s"
	fi
	if wait_sql "$END_Q" 120; then
		step "Transaction end" pass "received by CitrineOS after unplug"
	else
		step "Transaction end" FAIL "not received by CitrineOS within 120 s"
	fi
fi
if wait_sql "$METER_Q" 5; then
	step "Meter values" pass "received by CitrineOS"
else
	step "Meter values" "not seen" ""
fi

# 6. Evidence. The upload-artifact action refuses file names with a colon,
# and the EVerest OCPP log files are named by time stamp, so rename them.
ocpp_logs >"$OUT/ocpp.log"
"${EVEREST_COMPOSE[@]}" cp manager:/tmp/everest_ocpp_logs "$OUT/everest_ocpp_logs" >/dev/null 2>&1 || true
for f in "$OUT"/everest_ocpp_logs/*:*; do
	[ -e "$f" ] && mv "$f" "${f//:/-}"
done
"${EVEREST_COMPOSE[@]}" logs --no-color manager >"$OUT/manager.log" 2>&1
grep -A1 'spike:' "$OUT/manager.log" || true
"${CSMS_COMPOSE[@]}" logs --no-color >"$OUT/citrineos.log" 2>&1
"${CSMS_COMPOSE[@]}" exec -T ocpp-db psql -U citrine -d citrine -c \
	"SELECT id, timestamp, origin, protocol, action, \"correlationId\", message::text FROM \"OCPPMessages\" ORDER BY id" \
	>"$OUT/ocpp-messages.txt" 2>&1 || true
# Also print them in the job log, which is readable without the artifact.
echo "::group::CitrineOS log: BootNotification and errors"
grep -iE 'bootnotification|error' "$OUT/citrineos.log" | cut -c1-400 | head -100
echo "::endgroup::"
echo "::group::OCPP messages stored by CitrineOS"
cat "$OUT/ocpp-messages.txt"
echo "::endgroup::"
{
	echo
	echo "OCPP messages stored by CitrineOS (origin, protocol, action, count):"
	echo
	echo '```text'
	"${CSMS_COMPOSE[@]}" exec -T ocpp-db psql -U citrine -d citrine -t -A -F ' ' -c \
		"SELECT origin, protocol, coalesce(action,'-'), count(*) FROM \"OCPPMessages\" GROUP BY 1,2,3 ORDER BY 1,3" 2>&1 || true
	echo '```'
} >>"$SUMMARY"

cat "$SUMMARY"
! grep -q '| FAIL |' "$SUMMARY"
