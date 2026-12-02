#!/usr/bin/env bash
###
# File: start-punktfunk.sh
# Project: bin
# -----
# Starts the punktfunk streaming host (https://git.unom.io/unom/punktfunk).
# punktfunk cannot capture X11, so it is pinned to the gamescope backend: each client
# connection spawns a headless gamescope running ${PUNKTFUNK_GAMESCOPE_APP} (Steam Big Picture).
###
set -e
source /usr/bin/common-functions.sh

# CATCH TERM SIGNAL:
_term() {
    kill -INT "$punktfunk_pid" 2>/dev/null
    counter=0
    while kill -0 "$punktfunk_pid" 2>/dev/null; do
        counter=$((counter + 1))
        [ "$counter" -gt 40 ] && kill -KILL "$punktfunk_pid" 2>/dev/null && break
        [ "$counter" -eq 20 ] && kill -TERM "$punktfunk_pid" 2>/dev/null
        sleep 0.5
    done
}
trap _term SIGTERM SIGINT


# CONFIGURE:
PUNKTFUNK_CONFIG_DIR="${PUNKTFUNK_CONFIG_DIR:-${USER_HOME:?}/.config/punktfunk}"
mkdir -p "${PUNKTFUNK_CONFIG_DIR}"
chmod 700 "${PUNKTFUNK_CONFIG_DIR}"
if [ ! -f "${PUNKTFUNK_CONFIG_DIR}/host.env" ]; then
    cp -vf /templates/punktfunk/host.env "${PUNKTFUNK_CONFIG_DIR}/host.env"
fi

# Load the persistent host settings (written by the web console too).
# Container environment variables set at `docker run` time take precedence.
container_env="$(export -p)"
set -a
. "${PUNKTFUNK_CONFIG_DIR}/host.env"
set +a
eval "${container_env}"

# The host must not touch the Xorg desktop: a nested Steam would otherwise open its window
# on :55, which punktfunk cannot capture. gamescope gives its children its own Xwayland.
unset DISPLAY WAYLAND_DISPLAY
export XDG_SESSION_TYPE="wayland"
export PUNKTFUNK_COMPOSITOR="${PUNKTFUNK_COMPOSITOR:-gamescope}"

# Wait for the audio stack (PipeWire) to be up; capture and audio both need it
for _ in $(seq 1 30); do
    [ -S "${XDG_RUNTIME_DIR:?}/pipewire-0" ] && break
    sleep 1
done

# Share the desktop dbus session (Steam and gamescope expect a session bus)
wait_for_desktop_dbus_session || true
[ -f /tmp/.dbus-desktop-session.env ] && export_desktop_dbus_session


# EXECUTE PROCESS:
echo "PUNKTFUNK: Starting punktfunk-host (compositor=${PUNKTFUNK_COMPOSITOR}, app='${PUNKTFUNK_GAMESCOPE_APP:-}')"
/usr/bin/dumb-init /usr/bin/punktfunk-host serve &
punktfunk_pid=$!


# WAIT FOR CHILD PROCESS:
wait "$punktfunk_pid"
