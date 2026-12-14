#!/bin/bash
# bm_test_keyring.sh <command...>   Runs a command in a private D-Bus session with its own unlocked, empty-password keyring in a
# temporary folder, so a test needs no person and the desktop's real keyring is never touched.
if [ -z "$BM_INNER" ]; then
    T=$(mktemp -d); export BM_INNER=$T
    dbus-run-session -- bash "$0" "$@"; R=$?
    rm -rf "$T"; exit $R
fi
export DISPLAY=${DISPLAY:-:0}
dbus-update-activation-environment DISPLAY XAUTHORITY XDG_RUNTIME_DIR 2>/dev/null
mkdir -p "$BM_INNER/data" "$BM_INNER/ctl"
printf '\n' | XDG_DATA_HOME="$BM_INNER/data" gnome-keyring-daemon --unlock --components=secrets --control-directory="$BM_INNER/ctl" > /dev/null 2>&1
sleep 1
echo "test keyring locked: $(busctl --user get-property org.freedesktop.secrets /org/freedesktop/secrets/aliases/default org.freedesktop.Secret.Collection Locked 2>&1)"
"$@"; R=$?
D=$(busctl --user status org.freedesktop.secrets 2>/dev/null | sed -n 's/^PID=//p'); [ -n "$D" ] && kill "$D"
exit $R
