#!/bin/bash
# Laptop -> Mac mini: copies the repo (no .git, no build trees) to ~/Github/GMBiometrics.
cd "$(dirname "$0")/../../.." || exit 1
tar cf - --exclude=.git --exclude=out GMBiometrics | ssh -o BatchMode=yes macmini 'cd ~/Github && tar xf -' 2>/dev/null
