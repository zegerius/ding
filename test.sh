#!/usr/bin/env bash
#
# Test suite for ding. Plays everything at volume 0, so it runs silently.

set -uo pipefail

DING="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)/bin/ding"
PASS=0
FAIL=0

now() { perl -MTime::HiRes=time -e 'printf "%.3f", time'; }

ok()   { PASS=$((PASS + 1)); printf '  \033[32mok\033[0m   %s\n' "$1"; }
bad()  { FAIL=$((FAIL + 1)); printf '  \033[31mFAIL\033[0m %s\n' "$1"; [ $# -gt 1 ] && printf '       %s\n' "$2"; }

check_exit() { # description, expected_code, command...
  local desc=$1 want=$2; shift 2
  local out; out=$("$@" 2>&1); local got=$?
  [ "$got" = "$want" ] && ok "$desc" || bad "$desc" "exit $got, wanted $want: $out"
}

contains() { # description, needle, command...
  local desc=$1 needle=$2; shift 2
  local out; out=$("$@" 2>&1)
  case $out in *"$needle"*) ok "$desc" ;; *) bad "$desc" "output lacked '$needle': $out" ;; esac
}

echo "ding test suite"
echo
echo "arguments and errors"
check_exit "--help exits 0"                0 "$DING" --help
check_exit "--list exits 0"                0 "$DING" --list
check_exit "unknown sound exits 1"         1 "$DING" nosuchsound
check_exit "unknown option exits 1"        1 "$DING" --nope
check_exit "non-numeric --repeat exits 1"  1 "$DING" -v 0 -n abc
check_exit "zero --repeat exits 1"         1 "$DING" -v 0 -n 0
check_exit "bad --volume exits 1"          1 "$DING" -v loud
check_exit "two sounds exits 1"            1 "$DING" ding double
contains  "unknown sound names available" "Available:" "$DING" nosuchsound
contains  "--list marks the default"      "(default)" "$DING" --list

echo
echo "sound resolution"
check_exit "bundled name plays"    0 "$DING" -v 0 ding
check_exit "default plays"         0 "$DING" -v 0
check_exit "file path plays"       0 "$DING" -v 0 "$(dirname "$DING")/../sounds/bell.wav"
for s in $("$DING" --list | tail -n +2 | awk '{print $1}'); do
  check_exit "sound '$s' plays" 0 "$DING" -v 0 "$s"
done

echo
echo "blocking behaviour  (airfryer is 2.05s)"
start=$(now); "$DING" -v 0 airfryer >/dev/null 2>&1; elapsed=$(echo "$(now) - $start" | bc)
if (( $(echo "$elapsed < 1.0" | bc) )); then
  ok "default returns immediately (${elapsed}s)"
else
  bad "default returns immediately" "took ${elapsed}s, expected under 1.0s"
fi

start=$(now); "$DING" -v 0 --wait airfryer >/dev/null 2>&1; elapsed=$(echo "$(now) - $start" | bc)
if (( $(echo "$elapsed > 1.5" | bc) )); then
  ok "--wait blocks until finished (${elapsed}s)"
else
  bad "--wait blocks until finished" "took ${elapsed}s, expected over 1.5s"
fi

start=$(now); "$DING" -v 0 --wait -n 2 complete >/dev/null 2>&1; elapsed=$(echo "$(now) - $start" | bc)
if (( $(echo "$elapsed > 1.2" | bc) )); then
  ok "--repeat 2 plays twice (${elapsed}s for a 0.99s sound)"
else
  bad "--repeat 2 plays twice" "took ${elapsed}s, expected over 1.2s"
fi

echo
echo "symlink resolution"
TMP=$(mktemp -d); ln -s "$DING" "$TMP/ding"
contains "finds sounds/ through a symlink" "airfryer" "$TMP/ding" --list
rm -rf "$TMP"

echo
printf '%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
