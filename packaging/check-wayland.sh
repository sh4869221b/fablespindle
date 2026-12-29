#!/usr/bin/env bash
# Run a normal native application in an empty CPU-only Wayland session.
set -Eeuo pipefail
trap 'echo "Wayland check failed at line $LINENO: $BASH_COMMAND" >&2' ERR

if [[ ${1:-} != --session ]]; then
    application=$(realpath "${1:?usage: check-wayland.sh /path/to/fablespindle}")
    test -x "$application"
    work=$(mktemp -d)
    export HOME="$work/home" XDG_RUNTIME_DIR="$work/runtime" XDG_CONFIG_HOME="$work/config"
    export XDG_DATA_HOME="$work/data" XDG_CACHE_HOME="$work/cache"
    unset DISPLAY WAYLAND_DISPLAY SWAYSOCK HYPRLAND_INSTANCE_SIGNATURE
    export XDG_CURRENT_DESKTOP=sway XDG_SESSION_TYPE=wayland
    export ATSPI_DBUS_IMPLEMENTATION=dbus-daemon
    mkdir -m700 "$HOME" "$XDG_RUNTIME_DIR" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"
    exec dbus-run-session -- "$0" --session "$application" "$work"
fi
application=$2
work=$3
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=1
export WLR_LIBINPUT_NO_DEVICES=1 LIBGL_ALWAYS_SOFTWARE=1
app_pid= ime_pid= sway_pid=
cleanup() {
    status=$?
    trap - EXIT
    for pid in "$app_pid" "$ime_pid" "$sway_pid"; do
        if [[ -n $pid ]]; then kill "$pid" 2>/dev/null || true; fi
    done
    if ((status)); then
        for log in "$work"/{sway,ime,app}.log; do
            if [[ -f $log ]]; then echo "=== $log ==="; tail -60 "$log"; fi
        done
    fi
    rm -rf "$work"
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
test "$(fcitx5-remote -m mozc)" = mozc

address=$(busctl --user call org.a11y.Bus /org/a11y/bus org.a11y.Bus GetAddress | cut -d'"' -f2)
test -n "$address"
root=/org/a11y/atspi/accessible/root
bus() { busctl --timeout=3 --address="$address" "$@"; }
atspi_ready() {
    local children
    children=$(bus call org.a11y.atspi.Registry "$root" org.a11y.atspi.Accessible GetChildren 2>/dev/null) || return 1
    dest=$(echo "$children" | cut -d'"' -f2)
    [[ $dest == :* ]] || return 1
    bus call "$dest" "$root" org.a11y.atspi.Accessible GetChildren >/dev/null 2>&1
}
open_app() {
    "$application" >"$work/app.log" 2>&1 &
    app_pid=$!
    wait_for 'AT-SPI application registration' atspi_ready
    wait_for 'initial library' find_node '新規作品' 43 >/dev/null
}
nodes() {
    bus call "$dest" "$root" org.a11y.atspi.Accessible GetChildren |
        grep -oE '/org/a11y/atspi/accessible/(control|item|dialog)/[0-9]+'
}
find_node() {
    local node name role
    for node in $(nodes); do
        name=$(bus --json=short get-property "$dest" "$node" org.a11y.atspi.Accessible Name 2>/dev/null | jq -r .data) || continue
        [[ $name == "$1" ]] || continue
        role=$(bus call "$dest" "$node" org.a11y.atspi.Accessible GetRole 2>/dev/null) || continue
        [[ $role == "u $2" ]] || continue
        echo "$node"
        return
    done
    return 1
}
node_for() {
    local node
    wait_for "accessible '$1'" find_node "$1" "$2" >/dev/null || return 1
    node=$(find_node "$1" "$2") || return 1
    echo "$node"
}
activate() {
    local node
    node=$(node_for "$1" "$2") || return 1
    test "$(bus call "$dest" "$node" org.a11y.atspi.Action DoAction i 0)" = 'b true'
    sleep .2
}
get_text() {
    busctl --address="$address" --timeout=3 --json=short -- call "$dest" "$1" org.a11y.atspi.Text GetText ii 0 -1 | jq -j '.data[0]'
}
text_matches() {
    local actual
    actual=$(get_text "$1" && printf ".") || return 1
    [[ ${actual%.} == "$2" ]]
}
focus() {
    test "$(bus call "$dest" "$1" org.a11y.atspi.Component GrabFocus)" = 'b true'
    sleep .2
}
show_region() {
    local x y width height
    read -r _ x y width height < <(bus call "$dest" "$1" org.a11y.atspi.Component GetExtents u 1)
    test "$width" -gt 0
    test "$height" -gt 0
    grim -g "$x,$y ${width}x${height}" "$2"
}
ctrl() { wtype -M ctrl -k "$1" -m ctrl; sleep .15; }
convert_text() {
    local field=$1 before=$2 expected=$3 label=$4
    focus "$field"
    fcitx5-remote -s mozc
    fcitx5-remote -o
    test "$(fcitx5-remote -n)" = mozc
    test "$(fcitx5-remote)" = 2
    show_region "$field" "$work/$label-before.png"
    wtype -d 35 kyouhaamenohi
    wtype -k space
    sleep .4
    text_matches "$field" "$before"
    show_region "$field" "$work/$label-converting.png"
    if cmp -s "$work/$label-before.png" "$work/$label-converting.png"; then echo "$label preedit did not render" >&2; return 1; fi
    for direction in Left Right Left Right Left Right Left Right Left Right Left Right; do
        wtype -M shift -k "$direction" -m shift
        sleep .25
        show_region "$field" "$work/$label-$direction.png"
        if cmp -s "$work/$label-converting.png" "$work/$label-$direction.png"; then echo "$label segment move $direction did not render" >&2; return 1; fi
        cp "$work/$label-$direction.png" "$work/$label-converting.png"
        text_matches "$field" "$before"
    done
    wtype -k Return
    wait_for "$label Japanese commit" text_matches "$field" "$expected"
    fcitx5-remote -c
    ctrl z
    wait_for "$label undo" text_matches "$field" "$before"
    ctrl y
    wait_for "$label redo" text_matches "$field" "$expected"
    ctrl a
    test "$(bus call "$dest" "$field" org.a11y.atspi.Text GetSelection i 0)" = "ii 0 ${#expected}"
    wtype -k End
    sleep .15
    show_region "$field" "$work/$label-cancel-before.png"
    fcitx5-remote -s mozc
    fcitx5-remote -o
    wtype -d 35 yamano
    sleep .25
    text_matches "$field" "$expected"
    show_region "$field" "$work/$label-cancel-preedit.png"
    if cmp -s "$work/$label-cancel-before.png" "$work/$label-cancel-preedit.png"; then echo "$label cancellation had no preedit" >&2; return 1; fi
    wtype -k Escape
    sleep .2
    fcitx5-remote -c
    wait_for "$label cancelled preedit" text_matches "$field" "$expected"
}
reconnect_atspi() {
    local launcher
    [[ $address == unix:path="$XDG_RUNTIME_DIR"/* ]]
    read -r _ launcher < <(busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus GetConnectionUnixProcessID s org.a11y.Bus)
    # The launcher belongs to our private D-Bus session and runtime directory.
    grep -zFxq "XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR" "/proc/$launcher/environ"
    kill "$launcher"
    wait_for 'AT-SPI disconnection' grep -q 'AT-SPI 接続が切れました' "$work/app.log"
    address=$(busctl --user call org.a11y.Bus /org/a11y/bus org.a11y.Bus GetAddress | cut -d'"' -f2)
    [[ $address == unix:path="$XDG_RUNTIME_DIR"/* ]]
    # Keep one virtual keyboard through focus transfer to the command palette.
    wtype -M ctrl -k k -m ctrl -s 400 -k Return
    wait_for 'AT-SPI reconnection' atspi_ready
}
close_app() {
    # Sway sends xdg_toplevel.close to the isolated application.
    swaymsg -s "$SWAYSOCK" '[app_id="fablespindle"] kill' | jq -e 'all(.[]; .success)' >/dev/null
    stopped() { ! kill -0 "$app_pid" 2>/dev/null; }
    if ! wait_for 'application exit' stopped; then
        for node in $(nodes); do bus --json=short get-property "$dest" "$node" org.a11y.atspi.Accessible Name || true; done
        return 1
    fi
    wait "$app_pid"
    app_pid=
}

open_app
fcitx5-remote -c
new=$(node_for '新規作品' 43)
test "$(bus call "$dest" "$new" org.a11y.atspi.Action DoAction i 0)" = 'b true'
title=$(node_for '新しい作品のタイトル' 79)
if bus call "$dest" "$new" org.a11y.atspi.Action DoAction i 0 2>/dev/null; then echo "stale action succeeded" >&2; exit 1; fi
focus "$title"
wtype WaylandBook
activate '決定    Enter' 43
activate '原稿' 35
activate '最初の章を追加' 43
title=$(node_for '章のタイトル' 79)
focus "$title"
ctrl a
wtype Chapter
activate '決定    Enter' 43
paper=$(node_for Chapter 61)
convert_text "$paper" '' '今日は雨の日' manuscript
ctrl a
reconnect_atspi
paper=$(node_for Chapter 61)
text_matches "$paper" '今日は雨の日'
test "$(bus call "$dest" "$paper" org.a11y.atspi.Text GetSelection i 0)" = 'ii 0 6'
ctrl s
sleep .4
ctrl m
activate '用途別モデルと指示…' 43
activate '発想・企画' 32
activate '指示を新規作成…' 43
title=$(node_for '発想・企画 の指示名' 79)
focus "$title"
wtype WaylandPrompt
activate '決定    Enter' 43
field=$(node_for '発想・企画 · WaylandPrompt' 79)
# Confirm a genuine multiline form, including an existing line before conversion.
wtype -M shift -k Return -m shift
convert_text "$field" $'\n' $'\n今日は雨の日' form
activate '決定    Enter' 43
wait_for 'saved prompt' find_node '指示を編集' 35 >/dev/null
wtype -k Escape
sleep .2
echo 'First run: manuscript and form committed.'
close_app

open_app
activate WaylandBook 32
activate '作品を開く' 43
activate '原稿' 35
paper=$(node_for Chapter 61)
wait_for 'reopened manuscript' text_matches "$paper" '今日は雨の日'
ctrl m
activate '用途別モデルと指示…' 43
activate '発想・企画' 32
activate '指示を編集' 35
field=$(node_for '発想・企画 · WaylandPrompt' 79)
wait_for 'reopened multiline form' text_matches "$field" $'\n今日は雨の日'
wtype -k Escape
sleep .2
echo 'Reopened manuscript and form verified.'
close_app
echo 'Wayland/Fcitx5/Mozc manuscript and multiline form regression passed.'
