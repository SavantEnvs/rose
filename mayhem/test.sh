#!/usr/bin/env bash
#
# mayhem/test.sh — known-answer tests for ROSE's YAML/JSON reader (Rose::Yaml / Sawyer::Yaml).
# Upstream ships no unit tests for this code, so the driver built by mayhem/build.sh parses each
# fixture in mayhem/tests/ and its canonical tree dump is diffed against the golden *.expected file.
set -uo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
cd "$SRC"

emit_ctrf() {
  local tool="$1" passed="$2" failed="$3" skipped="${4:-0}" pending="${5:-0}" other="${6:-0}"
  local tests=$(( passed + failed + skipped + pending + other ))
  cat > "${CTRF_REPORT:-$SRC/ctrf-report.json}" <<JSON
{
  "results": {
    "tool": { "name": "$tool" },
    "summary": {
      "tests": $tests,
      "passed": $passed,
      "failed": $failed,
      "pending": $pending,
      "skipped": $skipped,
      "other": $other
    }
  }
}
JSON
  printf 'CTRF {"results":{"tool":{"name":"%s"},"summary":{"tests":%d,"passed":%d,"failed":%d,"pending":%d,"skipped":%d,"other":%d}}}\n' \
    "$tool" "$tests" "$passed" "$failed" "$pending" "$skipped" "$other"
  [ "$failed" -eq 0 ]
}

DRIVER=mayhem/build-test/yaml_check
if [ ! -x "$DRIVER" ]; then
  echo "missing $DRIVER — run mayhem/build.sh first" >&2
  emit_ctrf "rose-yaml-golden" 0 1
  exit 1
fi

passed=0 failed=0
for f in mayhem/tests/*.yaml mayhem/tests/*.json; do
  args=()
  case "$f" in *.json) args=(--json) ;; esac
  expected="$f.expected"
  actual="$("$DRIVER" "${args[@]}" "$f" 2>&1; echo "exit=$?")"
  if diff -u "$expected" <(printf '%s\n' "$actual"); then
    echo "PASS $f"; passed=$((passed + 1))
  else
    echo "FAIL $f"; failed=$((failed + 1))
  fi
done
emit_ctrf "rose-yaml-golden" "$passed" "$failed"
