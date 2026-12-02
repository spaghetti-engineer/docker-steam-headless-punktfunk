#!/usr/bin/env bash
###
# File: start-pipewire.sh
# Project: bin
# -----
# Starts one part of the PipeWire audio stack (pipewire, wireplumber or pipewire-pulse).
# This replaces the former PulseAudio daemon. pipewire-pulse listens on the same
# PulseAudio socket (${PULSE_SOCKET_DIR}/pulse-socket) via
# /etc/pipewire/pipewire-pulse.conf.d/10-steam-headless.conf.
###
set -e
source /usr/bin/common-functions.sh

component="${1:?usage: start-pipewire.sh pipewire|wireplumber|pipewire-pulse}"

# CATCH TERM SIGNAL:
_term() {
    kill -TERM "$component_pid" 2>/dev/null
}
trap _term SIGTERM SIGINT

wait_for_pipewire() {
    local runtime_dir="${XDG_RUNTIME_DIR:?}"
    for _ in $(seq 1 30); do
        [ -S "${runtime_dir}/pipewire-0" ] && return 0
        sleep 1
    done
    echo "PIPEWIRE: Timed out waiting for the PipeWire core socket in ${runtime_dir}"
    return 1
}

# EXECUTE PROCESS:
case "${component}" in
    pipewire)
        echo "PIPEWIRE: Starting pipewire core"
        /usr/bin/pipewire &
        ;;
    wireplumber)
        wait_for_pipewire
        echo "PIPEWIRE: Starting wireplumber session manager"
        /usr/bin/wireplumber &
        ;;
    pipewire-pulse)
        wait_for_pipewire
        echo "PIPEWIRE: Starting pipewire-pulse (PulseAudio socket ${PULSE_SERVER:-})"
        /usr/bin/pipewire-pulse &
        ;;
    *)
        echo "PIPEWIRE: Unknown component '${component}'"
        exit 1
        ;;
esac
component_pid=$!

# WAIT FOR CHILD PROCESS:
wait "$component_pid"
