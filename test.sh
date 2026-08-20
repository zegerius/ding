#!/usr/bin/env bash
#
# Test suite for ding. Plays everything at volume 0, so it runs silently.

set -uo pipefail

REPO="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DING="$REPO/bin/ding"

# Keep the suite away from the real stored default.
export XDG_CONFIG_HOME=$(mktemp -d)
trap 'rm -rf "$XDG_CONFIG_HOME"' EXIT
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
check_exit "bad --gap exits 1"             1 "$DING" -v 0 -g soon
check_exit "--set-default needs a name"    1 "$DING" --set-default
check_exit "--set-default rejects unknown" 1 "$DING" --set-default nosuchsound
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
echo "stored default"
"$DING" --unset-default >/dev/null
contains "built-in default is airfryer"  "airfryer        " "$DING" --list
check_exit "--set-default succeeds"    0 "$DING" --set-default double
contains "stored default is used"      "double" "$DING" --set-default double
out=$("$DING" --list | grep '(default)' | awk '{print $1}')
[ "$out" = "double" ] && ok "--list reflects stored default" \
  || bad "--list reflects stored default" "marked '$out', wanted 'double'"
out=$(DING_SOUND=bell "$DING" --list | grep '(default)' | awk '{print $1}')
[ "$out" = "bell" ] && ok "DING_SOUND overrides stored default" \
  || bad "DING_SOUND overrides stored default" "marked '$out', wanted 'bell'"
"$DING" --unset-default >/dev/null
out=$("$DING" --list | grep '(default)' | awk '{print $1}')
[ "$out" = "airfryer" ] && ok "--unset-default restores built-in" \
  || bad "--unset-default restores built-in" "marked '$out', wanted 'airfryer'"

echo
echo "spliced repeats  (one afplay call, not N)"
# complete is 0.66s; 5 plays at gap 0 plus 0.30s lead-in is ~3.6s of audio.
# Looping afplay would add ~0.8s of process startup per extra play.
start=$(now); "$DING" -v 0 --wait -n 5 -g 0 complete >/dev/null 2>&1
elapsed=$(echo "$(now) - $start" | bc)
if (( $(echo "$elapsed < 5.0" | bc) )); then
  ok "5 repeats stay near audio length (${elapsed}s, looping would be ~7s)"
else
  bad "5 repeats stay near audio length" "took ${elapsed}s"
fi

start=$(now); "$DING" -v 0 --wait -n 4 -g 0.5 complete >/dev/null 2>&1
gapped=$(echo "$(now) - $start" | bc)
start=$(now); "$DING" -v 0 --wait -n 4 -g 0 complete >/dev/null 2>&1
tight=$(echo "$(now) - $start" | bc)
if (( $(echo "$gapped - $tight > 1.2" | bc) )); then
  ok "--gap 0.5 adds ~1.5s over --gap 0 (${tight}s vs ${gapped}s)"
else
  bad "--gap changes spacing" "gap 0 took ${tight}s, gap 0.5 took ${gapped}s"
fi

spliced=$("$DING" --wait -v 0 -n 3 complete 2>&1; echo done)
[ "$spliced" = "done" ] && ok "repeat playback is silent on stdout" \
  || bad "repeat playback is silent on stdout" "$spliced"

echo
echo "blocking behaviour  (airfryer is 1.75s)"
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


echo
echo "symlink resolution"
TMP=$(mktemp -d); ln -s "$DING" "$TMP/ding"
contains "finds sounds/ through a symlink" "airfryer" "$TMP/ding" --list
rm -rf "$TMP"

echo
printf '%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
