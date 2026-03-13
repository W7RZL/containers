#!/bin/sh
# update-port.sh — Called by gluetun when a forwarded port is assigned.
# Gluetun replaces {{PORT}} before executing this script.
# Transmission RPC requires a session ID (CSRF protection), so we:
#   1. Make a request, get the 409 + session header
#   2. Retry with the session header

PORT="$1"
RPC_URL="http://127.0.0.1:9091/transmission/rpc"
RPC_BODY="{\"method\":\"session-set\",\"arguments\":{\"peer-port\":${PORT}}}"

# Auth — these env vars are set in docker-compose.yml on the gluetun service
AUTH=""
if [ -n "$TRANSMISSION_USER" ] && [ -n "$TRANSMISSION_PASS" ]; then
  AUTH="--user=${TRANSMISSION_USER}:${TRANSMISSION_PASS}"
fi

# Wait for Transmission to be ready (it shares our network namespace)
RETRIES=0
while [ $RETRIES -lt 30 ]; do
  wget -qO /dev/null $AUTH http://127.0.0.1:9091/ 2>/dev/null && break
  RETRIES=$((RETRIES + 1))
  echo "Waiting for Transmission to start... (attempt $RETRIES)"
  sleep 2
done

if [ $RETRIES -eq 30 ]; then
  echo "ERROR: Transmission not responding after 60 seconds"
  exit 1
fi

# First request to get session ID (will 409)
SESSION_ID=$(wget -qO- --server-response $AUTH \
  --header "Content-Type: application/json" \
  --post-data "$RPC_BODY" "$RPC_URL" 2>&1 \
  | grep -i "X-Transmission-Session-Id:" | awk '{print $2}' | tr -d '\r')

if [ -z "$SESSION_ID" ]; then
  echo "ERROR: Could not get Transmission session ID"
  exit 1
fi

# Retry with session ID
RESULT=$(wget -qO- $AUTH \
  --header "Content-Type: application/json" \
  --header "X-Transmission-Session-Id: ${SESSION_ID}" \
  --post-data "$RPC_BODY" "$RPC_URL" 2>&1)

echo "Updated Transmission peer port to ${PORT}: ${RESULT}"
