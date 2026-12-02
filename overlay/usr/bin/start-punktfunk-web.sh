#!/usr/bin/env bash
###
# File: start-punktfunk-web.sh
# Project: bin
# -----
# Starts the punktfunk web console on https://<host>:47992 (mirrors the punktfunk-web
# systemd user unit shipped by the punktfunk-web package).
###
set -e

# CATCH TERM SIGNAL:
_term() {
    kill -TERM "$web_pid" 2>/dev/null
}
trap _term SIGTERM SIGINT

PUNKTFUNK_CONFIG_DIR="${PUNKTFUNK_CONFIG_DIR:-${USER_HOME:?}/.config/punktfunk}"

# Generate the console login password on first start and wait for the host to write
# its management token and certificate (same pre-start as punktfunk-web-init.service)
/usr/share/punktfunk-web/web-init.sh 60

# Force the console password from the container environment, if one was given
if [ -n "${PUNKTFUNK_WEB_PASSWORD:-}" ]; then
    (umask 077; printf 'PUNKTFUNK_UI_PASSWORD=%s\n' "${PUNKTFUNK_WEB_PASSWORD}" >"${PUNKTFUNK_CONFIG_DIR}/web-password")
fi

set -a
for env_file in host.env mgmt-token web-password mgmt-endpoint; do
    [ -f "${PUNKTFUNK_CONFIG_DIR}/${env_file}" ] && . "${PUNKTFUNK_CONFIG_DIR}/${env_file}"
done
PORT="${PUNKTFUNK_WEB_PORT:-47992}"
PUNKTFUNK_UI_TLS_CERT="${PUNKTFUNK_CONFIG_DIR}/cert.pem"
PUNKTFUNK_UI_TLS_KEY="${PUNKTFUNK_CONFIG_DIR}/key.pem"
PUNKTFUNK_UI_SECURE=1
set +a

echo "PUNKTFUNK-WEB: Starting the web console on port ${PORT}"
/usr/bin/punktfunk-web-server &
web_pid=$!

wait "$web_pid"
