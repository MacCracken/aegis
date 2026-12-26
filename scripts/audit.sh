#!/bin/sh
# audit.sh — local one-shot equivalent of CI's quality gates.
# Run before pushing. Mirrors `.github/workflows/ci.yml` so anything
# that passes here passes in CI (modulo aarch64 cross-build which
# requires cycc_aarch64 in the toolchain bundle).
#
# Usage: ./scripts/audit.sh
# Exits non-zero on the first failed gate.

set -e

# Run from project root — every other path is relative.
cd "$(dirname "$0")/.."

red()   { printf '\033[31m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }
gate()  { printf '\n--- %s ---\n' "$*"; }

# DCE build that fails the audit when the compiler does. Piped into `tail`,
# the status was tail's, and the gates after it ran an old binary in build/.
build() {
    out=$(CYRIUS_DCE=1 cyrius build "$@" 2>&1) || {
        echo "$out" | tail -30
        red "build FAILED: $*"
        exit 1
    }
    echo "$out" | tail -1
}

gate "deps"
cyrius deps

gate "syntax"
for f in src/*.cyr; do
    cyrius check --with-deps "$f"
done

gate "format"
# `cyrius fmt <file>` rewrites in place and prints nothing; `--check` is
# the non-mutating gate (non-zero exit + the first differing line).
fail=0
for f in src/*.cyr tests/*.tcyr tests/*.bcyr tests/*.fcyr; do
    [ -f "$f" ] || continue
    cyrius fmt --check "$f" || fail=1
done
[ "$fail" -eq 0 ] || { red "fmt drift — run: cyrius fmt <file>"; exit 1; }
green "fmt clean"

gate "lint"
fail=0
for f in src/*.cyr tests/*.tcyr tests/*.bcyr tests/*.fcyr; do
    [ -f "$f" ] || continue
    # `|| true`: since cyrius 6.5.19 lint's syntax pre-pass can exit
    # non-zero. Under `set -e` a bare assignment would abort the whole
    # audit here, before the warnings it is about to grep are ever shown.
    out=$(cyrius lint "$f" 2>&1) || true
    if echo "$out" | grep -qE '^\s*warn '; then
        red "$f:"
        echo "$out" | grep '^\s*warn '
        fail=1
    fi
done
[ "$fail" -eq 0 ] || { red "lint warnings"; exit 1; }
green "lint clean"

gate "vet (include-graph audit)"
cyrius vet src/main.cyr > /dev/null
green "vet ok"

gate "api surface (drift gate)"
scripts/check-api-surface.sh | tail -1 | grep -q '^ok' \
    || { red "api surface drift — regenerate via scripts/check-api-surface.sh --update"; exit 1; }
green "api surface matches snapshot"

gate "build (DCE)"
mkdir -p build
build src/main.cyr build/aegis
size=$(wc -c < build/aegis)
green "aegis: ${size} bytes"

gate "ELF check"
xxd -l 4 build/aegis | grep -q "7f45 4c46" && green "ELF magic ok" \
    || { red "build/aegis is not an ELF"; exit 1; }

gate "build (agnos)"
# Compile only, as in CI: the daemon and the suite. Running them takes an
# agnos kernel (docs/development/roadmap.md, 1.4.x).
build --agnos src/main.cyr build/aegis-agnos
build --agnos tests/aegis.tcyr build/aegis-tests-agnos

gate "smoke"
out=$(./build/aegis 2>&1)
echo "$out" | grep -q "aegis ready" && green "smoke ok" \
    || { red "smoke output: $out"; exit 1; }

gate "tests"
# Must not pipe directly — the pipeline's status would be tail's, so a red
# suite could not fail the audit. Capture, then decide.
test_out=$(cyrius test tests/aegis.tcyr 2>&1) || {
    echo "$test_out" | tail -30
    red "tests FAILED"
    exit 1
}
echo "$test_out" | tail -2

gate "tests (aarch64, qemu-user)"
# Mirrors CI. Best-effort locally: needs cycc_aarch64 in the toolchain and
# qemu-aarch64 on PATH. The x86_64 run above cannot see a per-arch constant
# (1.2.1's x86_64-only O_NOFOLLOW, docs/audit/2026-11-04-audit.md F-28).
if [ -x "$HOME/.cyrius/bin/cycc_aarch64" ] && command -v qemu-aarch64 >/dev/null 2>&1; then
    for t in tests/*.tcyr; do
        [ -f "$t" ] || continue
        name=$(basename "$t" .tcyr)
        build --aarch64 "$t" "build/${name}_aarch64"
        arm_out=$(qemu-aarch64 "build/${name}_aarch64" 2>&1) || {
            echo "$arm_out" | grep -E 'FAIL|passed' | tail -30
            red "aarch64 tests FAILED"
            exit 1
        }
        echo "$arm_out" | tail -1
    done
else
    printf 'skipped: needs cycc_aarch64 and qemu-aarch64 (CI runs it)\n'
fi

gate "fuzz"
for f in tests/*.fcyr; do
    [ -f "$f" ] || continue
    name=$(basename "$f" .fcyr)
    build "$f" "build/fuzz_$name"                # not build/aegis: the daemon
    timeout 10 "build/fuzz_$name" || { red "FUZZ CRASH: $name"; exit 1; }
done

gate "bench"
for b in tests/*.bcyr; do
    [ -f "$b" ] || continue
    name=$(basename "$b" .bcyr)
    build "$b" "build/bench_$name"
    "build/bench_$name"
done

gate "security pattern scan"
fail=0
scan() {
    label="$1"; pat="$2"
    hits=$(grep -rn "$pat" src/ 2>/dev/null | awk -F: '
        { line=$3; for(i=4;i<=NF;i++) line=line":"$i;
          sub(/^[[:space:]]+/,"",line);
          if (substr(line,1,1) != "#") print $1":"$2":"line }')
    if [ -n "$hits" ]; then
        red "FAIL: $label"
        echo "$hits"
        fail=1
    fi
}
scan "raw execve"     'syscall( *59'
scan "shadow access"  '"/etc/shadow"'
scan "writes to /bin"  '"/bin/'
scan "writes to /sbin" '"/sbin/'

awk -F: '
    /var [A-Za-z_][A-Za-z0-9_]*\[[0-9]+\]/ {
        match($0, /\[[0-9]+\]/); s=substr($0,RSTART+1,RLENGTH-2); n=s+0;
        if (n >= 65536) print FILENAME":"NR": FAIL large static buffer ("n" bytes): "$0
        else if (n >= 4096) print FILENAME":"NR": warn fn-scope buffer ("n" bytes): "$0
    }' src/*.cyr | tee /tmp/aegis_bigbuf.txt
if grep -q "^.*: FAIL " /tmp/aegis_bigbuf.txt; then fail=1; fi
rm -f /tmp/aegis_bigbuf.txt

[ "$fail" -eq 0 ] && green "security scan clean" || { red "security scan FAIL"; exit 1; }

gate "docs"
missing=0
for d in README.md CHANGELOG.md VERSION CONTRIBUTING.md SECURITY.md CODE_OF_CONDUCT.md LICENSE cyrius.cyml; do
    [ -f "$d" ] && green "  OK: $d" || { red "  MISSING: $d"; missing=1; }
done
[ "$missing" -eq 0 ] || exit 1

v=$(cat VERSION | tr -d '[:space:]')
# The release heading, not the bare number: "1.2.1" also matches a dep
# version elsewhere in the file, which is how 1.2.1 passed before its entry.
grep -qF "## [$v]" CHANGELOG.md || { red "FAIL: no ## [$v] heading in CHANGELOG.md"; exit 1; }
grep -q '^version = "\${file:VERSION}"' cyrius.cyml || {
    red "FAIL: cyrius.cyml version must be \${file:VERSION}"; exit 1; }
green "  version $v consistent"

printf '\n'
green "=== aegis audit: PASSED ==="
