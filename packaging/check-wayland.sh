#!/usr/bin/env bash
# Run a normal native application in an empty CPU-only Wayland session.
set -Eeuo pipefail
trap 'echo "Wayland check failed at line $LINENO: $BASH_COMMAND" >&2' ERR

if [[ ${1:-} != --session ]]; then
    application=$(realpath "${1:?usage: check-wayland.sh /path/to/fablespindle /path/to/wayland-check}")
    check=$(realpath "${2:?usage: check-wayland.sh /path/to/fablespindle /path/to/wayland-check}")
    test -x "$application"
    test -x "$check"
    work=$(mktemp -d)
    export HOME="$work/home" XDG_RUNTIME_DIR="$work/runtime" XDG_CONFIG_HOME="$work/config"
    export XDG_DATA_HOME="$work/data" XDG_CACHE_HOME="$work/cache"
    unset DISPLAY WAYLAND_DISPLAY SWAYSOCK HYPRLAND_INSTANCE_SIGNATURE
    export XDG_CURRENT_DESKTOP=sway XDG_SESSION_TYPE=wayland
    export ATSPI_DBUS_IMPLEMENTATION=dbus-daemon
    mkdir -m700 "$HOME" "$XDG_RUNTIME_DIR" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"
    status=0
    dbus-run-session -- "$0" --session "$application" "$check" "$work" || status=$?
    if ((status)); then
        for log in "$work"/{sway,ime,app}.log; do
            if [[ -f $log ]]; then echo "=== $log ==="; tail -60 "$log"; fi
        done
    fi
    # D-Bus activated companions may be retiring their state after the session
    # exits. Remove the isolated directory only once the session has stopped.
    for ((attempt=0;attempt<20;attempt++)); do
        if rm -rf "$work" 2>/dev/null; then exit "$status"; fi
        sleep .1
    done
    echo "Cannot remove isolated Wayland directory: $work" >&2
    exit 1
fi
application=$2
check=$3
work=$4
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=1
export WLR_LIBINPUT_NO_DEVICES=1 LIBGL_ALWAYS_SOFTWARE=1
ime_pid= sway_pid=
cleanup() {
    status=$?
    trap - EXIT
    for pid in "$ime_pid" "$sway_pid"; do
        if [[ -n $pid ]]; then kill "$pid" 2>/dev/null || true; fi
    done
    for pid in "$ime_pid" "$sway_pid"; do
        if [[ -n $pid ]]; then wait "$pid" 2>/dev/null || true; fi
    done
    exit "$status"
}
trap cleanup EXIT

wait_for() {
    local description=$1
    shift
    for ((attempt=0;attempt<150;attempt++)); do
        if "$@"; then return; fi
        sleep .1
    done
    echo "Timed out: $description" >&2
    return 1
}
cat > "$work/sway.conf" <<'CONFIG'
xwayland disable
output HEADLESS-1 mode 1280x1000
default_border none
default_floating_border none
seat seat0 fallback true
font pango:Noto Sans CJK JP 10
CONFIG
sway -c "$work/sway.conf" >"$work/sway.log" 2>&1 &
sway_pid=$!
wayland_ready() {
    for socket in "$XDG_RUNTIME_DIR"/sway-ipc.*.sock; do
        if [[ -S $socket ]]; then export SWAYSOCK=$socket; break; fi
    done
    for socket in "$XDG_RUNTIME_DIR"/wayland-*; do
        if [[ -S $socket && -n ${SWAYSOCK:-} ]]; then export WAYLAND_DISPLAY=${socket##*/}; return; fi
    done
    return 1
}
wait_for 'virtual Wayland compositor' wayland_ready
dbus-update-activation-environment WAYLAND_DISPLAY

mkdir "$XDG_CONFIG_HOME/fcitx5"
cat > "$XDG_CONFIG_HOME/fcitx5/profile" <<'CONFIG'
[Groups/0]
Name=Default
Default Layout=us
DefaultIM=mozc

[Groups/0/Items/0]
Name=keyboard-us

[Groups/0/Items/1]
Name=mozc

[GroupOrder]
0=Default
CONFIG
# Keep the input-method protocol active while suppressing its separate candidate
# popup; screenshot comparisons then measure FableSpindle's own rendering.
fcitx5 -D --disable notifications,clipboard,xcb,classicui,kimpanel >"$work/ime.log" 2>&1 &
ime_pid=$!
wait_for 'Fcitx5 bus' fcitx5-remote --check >/dev/null
"$check" "$application" "$work"
