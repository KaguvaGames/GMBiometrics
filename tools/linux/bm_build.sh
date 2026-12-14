#!/bin/bash
# On the Ubuntu VM: builds libGMBiometrics.so in the 22.04 area (jammy) and prints the newest system library versions it needs.
cd ~/Github/GMBiometrics/source/GMBiometrics_gml/extensions/GMBiometrics/source || exit 1
rm -rf out
jammy cmake --preset linux-clang-x64-release > /tmp/bm_cmake.log 2>&1 </dev/null && jammy cmake --build --preset linux-clang-x64-release >> /tmp/bm_cmake.log 2>&1 </dev/null
echo "build exit $?"; grep -E "error|warning: |undefined" /tmp/bm_cmake.log | head -20; tail -2 /tmp/bm_cmake.log
cd .. && ls -la libGMBiometrics.so && objdump -T libGMBiometrics.so | grep -oE "GLIBC_[0-9.]+|GLIBCXX_[0-9.]+" | sort -Vu | awk -F_ '{m[$1]=$2} END{for(k in m) print k, m[k]}'
