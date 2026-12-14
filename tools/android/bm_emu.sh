#!/bin/bash
# On the Mac mini:  bash bm_emu.sh <apk> [none] [pin] [finger]
# Runs the AutotestMatch APK on the shared Android emulator in each state asked for, answering its "WAIT ..." lines:
#   none = no screen lock, pin = a test PIN, finger = PIN + one fingerprint (a second one is enrolled during the run).
# Holds the emulator's lock (~/emu/.lock) and always removes the fingerprints, the PIN and the app again.
export JAVA_HOME=~/tools/jdk17/Contents/Home ANDROID_HOME=~/Library/Android/sdk
A="$ANDROID_HOME/platform-tools/adb -s emulator-5554"; APK=$1; shift; PKG=com.kaguva.gmbiometrics; PIN=1234   # only for this emulator
O=~/emu/gmbm; rm -rf $O; mkdir -p $O; L=~/emu/.lock
# a busy Mac makes Android's prompts appear minutes late: wait (up to 2 h) until its load is under 30
for i in $(seq 1 240); do [ "$(sysctl -n vm.loadavg | awk '{print int($2)}')" -lt 30 ] && break; sleep 30; done; echo "start $(date +%T), load $(sysctl -n vm.loadavg)"
for i in $(seq 1 360); do mkdir $L 2>/dev/null && break; P0=$(cat $L/pid 2>/dev/null); [ -n "$P0" ] && ! kill -0 $P0 2>/dev/null && rm -rf $L; sleep 5; done
[ -d $L ] && [ ! -f $L/pid ] && echo $$ > $L/pid; [ "$(cat $L/pid 2>/dev/null)" = $$ ] || { echo "emulator busy"; exit 9; }

sh_() { $A shell "$@" </dev/null; }
shot() { $A exec-out screencap -p > $O/$1.png </dev/null; }
ui() { sh_ rm -f /data/local/tmp/ui.xml; sh_ uiautomator dump /data/local/tmp/ui.xml >/dev/null 2>&1; sh_ cat /data/local/tmp/ui.xml 2>/dev/null | sed 's/></>\
</g' > $O/ui.xml; }
tap() { # tap <regex on a node's text / resource-id>: taps its middle
    ui; local b=$(grep -iE "$1" $O/ui.xml | head -1 | sed -n 's/.*bounds="\[\([0-9]*\),\([0-9]*\)\]\[\([0-9]*\),\([0-9]*\)\]".*/\1 \2 \3 \4/p')
    [ -z "$b" ] && return 1; set -- $b; sh_ input tap $(( ($1 + $3) / 2 )) $(( ($2 + $4) / 2 )); }
finger() { $A emu finger touch $1 >/dev/null </dev/null; sleep 0.6; $A emu finger remove >/dev/null </dev/null; }
pin() { sh_ input text $PIN; sleep 0.5; sh_ input keyevent 66; }
enrolled() { sh_ dumpsys fingerprint | tr -d '\r' | sed -n 's/.*"count":\([0-9]*\).*/\1/p' | head -1; }
enroll() { # enroll <finger id>: through the Settings screens
    local before=$(enrolled); sh_ am start -W -a android.settings.FINGERPRINT_ENROLL >/dev/null 2>&1; sleep 3
    for i in $(seq 1 80); do
        ui
        if grep -qiE 'password_entry|lockPassword|Confirm your PIN|re-enter your PIN' $O/ui.xml; then pin; sleep 2
        elif grep -qiE 'text="(I agree|More|Next|Agree|Start)"' $O/ui.xml; then tap 'text="(I agree|More|Next|Agree|Start)"'; sleep 1.5
        else finger $1; sleep 0.7; fi
        [ "$(enrolled)" -gt "${before:-0}" ] 2>/dev/null && break
    done
    tap 'text="(Done|Finish)"'; sleep 1; echo "fingerprints enrolled: $(enrolled)"; }
clean() { sh_ am force-stop $PKG; sh_ locksettings clear --old $PIN 2>&1 | tail -1; sh_ am force-stop com.android.settings; $A uninstall $PKG >/dev/null 2>&1 </dev/null
    sh_ input keyevent 224; sh_ wm dismiss-keyguard; sh_ input keyevent 3; sleep 2
    echo "left behind: lock disabled=$(sh_ locksettings get-disabled) secure=$(sh_ dumpsys trust | grep -c 'secure=1') fingerprints=$(enrolled)"; }
trap 'clean; rm -rf $L' EXIT
bash ~/tools/emu_start.sh </dev/null >/dev/null 2>&1

waiting() { # the check that asked is still open (an answer sent later would hit the next check's prompt)
    $A logcat -d </dev/null | grep -a 'GMBiometrics autotest' | tr -d '\r' | awk -v n=$N '/autotest\] WAIT /{c++} {l=$0} END{exit !(c==n && l ~ /autotest\] WAIT /)}'; }
prompt() { for k in $(seq 1 60); do sh_ dumpsys window | grep -q 'mCurrentFocus.*BiometricPrompt' && break; waiting || return 1; sleep 1; done; sleep 2; }
fingers() { for k in $(seq 1 $2); do waiting || break; finger $1; sleep 2; done; } # fingers <id> <most touches>: until answered
answer() {
    [ $1 = nobody ] || [ $1 = enroll ] || prompt; shot "$STATE-$N-$1"
    case $1 in
        finger) fingers 1 60;;
        wrong-right) finger 9; sleep 1.5; shot "$STATE-$N-wrong"; fingers 1 60;;
        lockout) fingers 9 40;;
        pin) for k in $(seq 1 12); do waiting || break # the prompt slides in, and may start on the fingerprint page
                 ui; grep -qiE 'lockPassword|password_entry' $O/ui.xml && { pin; sleep 5; continue; }
                 tap 'text="(Use PIN|Use screen lock|Use password)"'; sleep 1.5
             done; cp $O/ui.xml $O/$STATE-$N-pin.xml;;
        back) for k in 1 2 3; do waiting || break # the first one may only hide the keyboard
                 sh_ input keyevent 4; sleep 3
             done;;
        cancel) tap 'text="Cancel"' || tap 'button_negative';;
        enroll) enroll 2; sh_ am start -n $ACT >/dev/null 2>&1;;
        nobody) ;;
    esac; }
run_state() {
    STATE=$1; N=0; local f=$O/$STATE.log seen=0
    $A uninstall $PKG >/dev/null 2>&1 </dev/null; $A install -r -g "$APK" </dev/null | tail -1
    ACT=$PKG/$(sh_ cmd package resolve-activity --brief $PKG | tr -d '\r' | tail -1 | sed 's#.*/##')
    $A logcat -c </dev/null; sh_ am start -W -n $ACT | grep Status
    local end=$(( $(date +%s) + 3000 ))
    while [ $(date +%s) -lt $end ]; do
        $A logcat -d </dev/null | grep -a 'GMBiometrics autotest' | sed 's/.*autotest\] //' | tr -d '\r' > $f
        local w=$(grep -c '^WAIT ' $f)
        if [ $w -gt $seen ]; then seen=$w; N=$w; answer "$(grep '^WAIT ' $f | sed -n ${w}p | cut -c6-)"; fi
        grep -q '^done RESULT' $f && break
        sh_ pidof $PKG >/dev/null || { echo "app gone"; break; }; sleep 0.7
    done
    $A logcat -d </dev/null > $O/$STATE.full.log; grep -E 'FATAL|signal [0-9]+ \(SIG' $O/$STATE.full.log | head -5
    grep -E '^(info|FAIL|PASS (match|set Bio|set a Bio|get it|authenticate))|^checks|^done' $f; }
for s in ${@:-none pin finger}; do
    echo "===== $s"
    case $s in
        none) ;;
        pin) sh_ locksettings set-pin $PIN;;
        finger) [ "$(sh_ locksettings verify --old $PIN | grep -c successfully)" = 1 ] || sh_ locksettings set-pin $PIN; enroll 1; [ "$(enrolled)" -gt 0 ] 2>/dev/null || { echo "no fingerprint enrolled: state skipped"; continue; };;
    esac
    run_state $s
done
