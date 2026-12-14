#!/bin/bash
# On the Ubuntu VM, in the desktop session: the storage code with a locked keyring (private D-Bus session) and with no
# default keyring (the VM's own session: it signs in by itself, so it has none). A keyring dialog shows for a few seconds.
H="$(cd "$(dirname "$0")" && pwd)"; E=$H/../../source/GMBiometrics_gml/extensions/GMBiometrics/source
I=$(find $E -name '*.h' -not -path '*/out/*' -printf '-I%h\n' | sort -u | tr '\n' ' ')
g++ -std=c++20 $I -I$E -I$E/code_gen -I$E/src -o /tmp/bm_states $H/bm_keyring_states.cpp $E/src/native/bm_linux.cpp -ldl -lpthread 2>&1 | grep -E 'error' | head
export DISPLAY=:0 XAUTHORITY=/run/user/$(id -u)/gdm/Xauthority XDG_RUNTIME_DIR=/run/user/$(id -u) DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u)/bus
echo "== locked keyring (private session)"; bash $H/bm_test_keyring.sh timeout 60 /tmp/bm_states locked "${1:-true}"
echo "== no default keyring (the desktop's session)"; timeout 60 /tmp/bm_states none "${1:-true}"
