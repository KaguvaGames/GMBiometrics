#!/bin/bash
# Laptop -> windowspc: copies the repo (no .git, no build trees) to C:\gmx\gmbiometrics and builds the DLL there.
cd "$(dirname "$0")/../../.." || exit 1
tar cf - --exclude=.git --exclude=out GMBiometrics | ssh -o BatchMode=yes windowspc "cd /d C:\gmx\gmbiometrics && tar xf -" 2>/dev/null
ssh -o BatchMode=yes windowspc "powershell -NoProfile -ExecutionPolicy Bypass -File C:\gmx\gmbiometrics\GMBiometrics\tools\windows\bm_build.ps1" 2>/dev/null
