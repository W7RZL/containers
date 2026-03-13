#!/bin/sh
# update-port.sh — Called by gluetun when a forwarded port is assigned.
# Gluetun replaces {{PORT}} before executing this script.
# Transmission RPC requires a session ID (CSRF protection), so we:
#   1. Make a request, get the 409 + session header
#   2. Retry with the session header

PORT="$1"
RPC_URL="http://127.0.0.1:9091/transmission/rpc"
RPC_BODY="{\"method\":\"session-set\",\"arguments\":{\"peer-port\":${PORT}}}"

# First request to get session ID (will 409)
SESSION_ID=$(wget -qO- --server-response --header "Content-Type: application/json" \
  --post-data "$RPC_BODY" "$RPC_URL" 2>&1 \
  | grep -i "X-Transmission-Session-Id:" | awk '{print $2}' | tr -d '\r')

if [ -z "$SESSION_ID" ]; then
  echo "ERROR: Could not get Transmission session ID"
  exit 1
fi

# Retry with session ID
RESULT=$(wget -qO- \
  --header "Content-Type: application/json" \
  --header "X-Transmission-Session-Id: ${SESSION_ID}" \
  --post-data "$RPC_BODY" "$RPC_URL" 2>&1)

echo "Updated Transmission peer port to ${PORT}: ${RESULT}"
