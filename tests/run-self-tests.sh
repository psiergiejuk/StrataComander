#!/bin/sh
# Runs every StrataComander self-test from scratch.
#
#   ./tests/run-self-tests.sh [path/to/strata-comander]
#
# Each test is headless; the script builds the fixtures it needs under /tmp and
# reports one PASS/FAIL line per suite. Exit code 0 means everything passed.

set -u
BIN=${1:-./build/strata-comander}
if [ ! -x "$BIN" ]; then
    echo "strata-comander not found at $BIN (build it first)" >&2
    exit 2
fi

fails=0

run() {
    name=$1
    shift
    out=$("$BIN" "$@" 2>&1)
    rc=$?
    line=$(printf '%s\n' "$out" | grep -E 'self-test[^:]*: (PASS|FAIL)' | tail -1)
    if [ $rc -eq 0 ]; then
        printf 'PASS  %-10s %s\n' "$name" "$line"
    else
        fails=$((fails + 1))
        printf 'FAIL  %-10s %s\n' "$name" "${line:-<no result line>}"
    fi
}

# --- fixtures ---------------------------------------------------------------
rm -rf /tmp/sc_fix
mkdir -p /tmp/sc_fix/l/sub /tmp/sc_fix/r /tmp/sc_fix/src/copy_src/nested /tmp/sc_fix/dst
printf 'alpha\n' > /tmp/sc_fix/l/demo.txt
printf 'bravo\n' > /tmp/sc_fix/l/sub/inner.txt
printf 'alpha\n' > /tmp/sc_fix/src/demo.txt
printf 'inner\n' > /tmp/sc_fix/src/copy_src/a.txt
printf 'nested\n' > /tmp/sc_fix/src/copy_src/nested/b.txt
i=1
: > /tmp/sc_fix/src/long.txt
while [ $i -le 150 ]; do
    printf 'line %03d of the long preview file\n' "$i" >> /tmp/sc_fix/src/long.txt
    i=$((i + 1))
done

# --- suites -----------------------------------------------------------------
run r45  --self-test-r45
run ui   --self-test-ui
run mouse --self-test-mouse --left tests --right tests

rm -rf /tmp/sc_fix/r; mkdir -p /tmp/sc_fix/r
run ops  --self-test-ops --left /tmp/sc_fix/l --right /tmp/sc_fix/r --select demo.txt

rm -rf /tmp/sc_fix/dst; mkdir -p /tmp/sc_fix/dst
run r44  --self-test-r44 --left /tmp/sc_fix/src --right /tmp/sc_fix/dst --select long.txt

echo
if [ $fails -eq 0 ]; then
    echo "all self-tests passed"
else
    echo "$fails suite(s) failed"
fi
exit $([ $fails -eq 0 ] && echo 0 || echo 1)
