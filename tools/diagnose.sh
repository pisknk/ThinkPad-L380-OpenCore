#!/bin/bash
# Read-only diagnostics for slow boot / sluggish Finder on the L380 hackintosh.
# Changes nothing. Run in Terminal on the Mac:  bash diagnose.sh > ~/Desktop/diag.txt 2>&1
# then share diag.txt.

section() { printf '\n===== %s =====\n' "$1"; }

section "macOS / boot-args / SIP"
sw_vers
nvram boot-args 2>/dev/null
csrutil status
sysctl -n hw.model

section "Boot timing (kernel start -> login window)"
sysctl kern.boottime
log show --last boot --style compact --predicate 'process == "loginwindow"' 2>/dev/null | sed -n '2p'

section "APFS TRIM at boot (long trim = slow boot that gets worse over time)"
log show --last boot --style compact --predicate 'eventMessage CONTAINS[c] "trims took" OR eventMessage CONTAINS[c] "spaceman_scan"' 2>/dev/null | tail -5

section "Storage model / TRIM / link"
system_profiler SPNVMeDataType SPSerialATADataType 2>/dev/null | grep -E 'Model|TRIM|Link Width|Link Speed|Capacity:' | sort -u
diskutil info / | grep -E 'Solid State|File System Personality|Sealed|Snapshot'
df -h /System/Volumes/Data

section "Graphics acceleration (want Metal support + ~1536 MB VRAM)"
system_profiler SPDisplaysDataType | grep -E 'Chipset|Device ID|VRAM|Metal|Resolution'

section "CPU power management (machdep.xcpm.mode should be 1)"
sysctl machdep.xcpm.mode 2>/dev/null
pmset -g | grep -E 'hibernatemode|standby|powernap|proximitywake|tcpkeepalive'

section "Third-party kexts loaded"
kmutil showloaded --list-only 2>/dev/null | grep -v com.apple

section "Spotlight / memory / top CPU users"
mdutil -s / 2>/dev/null
memory_pressure 2>/dev/null | tail -1
ps -Ao pcpu,pmem,comm -r | head -12

section "Startup items"
ls /Library/LaunchAgents /Library/LaunchDaemons ~/Library/LaunchAgents 2>/dev/null
osascript -e 'tell application "System Events" to get the name of every login item' 2>/dev/null

section "Kernel panics / slow-boot hints from last boot"
ls -t /Library/Logs/DiagnosticReports 2>/dev/null | grep -iE 'panic|stall|spin|hang' | head -5
log show --last boot --style compact --predicate 'eventMessage CONTAINS[c] "timeout" AND process == "kernel"' 2>/dev/null | tail -10
