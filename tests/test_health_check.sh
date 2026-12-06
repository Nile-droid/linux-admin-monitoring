#!/usr/bin/env bash
# ==============================================================================
# Linux Administration & Monitoring Automation Project
# Health Check Test Suite (tests/test_health_check.sh)
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=scripts/common.sh
source "${PROJECT_ROOT}/scripts/common.sh"

TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

assert_command_success() {
  local test_name="$1"
  shift
  TESTS_RUN=$(( TESTS_RUN + 1 ))

  if "$@" >/dev/null 2>&1; then
    log_success "  [PASS] ${test_name}"
    TESTS_PASSED=$(( TESTS_PASSED + 1 ))
  else
    log_error "  [FAIL] ${test_name} (Command '$*' failed)"
    TESTS_FAILED=$(( TESTS_FAILED + 1 ))
  fi
}

log_header "Running Health Check Tests (test_health_check.sh)"

# Test 1: Syntax Validation
assert_command_success "Syntax check: scripts/health-check.sh" bash -n "${PROJECT_ROOT}/scripts/health-check.sh"

# Test 2: Help Flag Output
assert_command_success "health-check.sh --help returns code 0" "${PROJECT_ROOT}/scripts/health-check.sh" --help

# Test 3: Standard Health Diagnostic Execution with Generous Thresholds
assert_command_success "health-check.sh with 99% thresholds passes" \
  "${PROJECT_ROOT}/scripts/health-check.sh" --threshold-disk 99 --threshold-mem 99

# Test 4: JSON Output Format Validity
TESTS_RUN=$(( TESTS_RUN + 1 ))
JSON_OUTPUT="$("${PROJECT_ROOT}/scripts/health-check.sh" --json)"
if command_exists python3; then
  if echo "${JSON_OUTPUT}" | python3 -m json.tool >/dev/null 2>&1; then
    log_success "  [PASS] health-check.sh --json produces valid JSON"
    TESTS_PASSED=$(( TESTS_PASSED + 1 ))
  else
    log_error "  [FAIL] health-check.sh --json produced invalid JSON!"
    TESTS_FAILED=$(( TESTS_FAILED + 1 ))
  fi
elif command_exists jq; then
  if echo "${JSON_OUTPUT}" | jq . >/dev/null 2>&1; then
    log_success "  [PASS] health-check.sh --json produces valid JSON (validated with jq)"
    TESTS_PASSED=$(( TESTS_PASSED + 1 ))
  else
    log_error "  [FAIL] health-check.sh --json produced invalid JSON!"
    TESTS_FAILED=$(( TESTS_FAILED + 1 ))
  fi
else
  log_info "  [SKIP] JSON validation tool (python3/jq) not installed"
  TESTS_PASSED=$(( TESTS_PASSED + 1 ))
fi

# Test 5: Check Required JSON Keys
for key in "hostname" "os" "cpu" "memory_mb" "disk" "services"; do
  TESTS_RUN=$(( TESTS_RUN + 1 ))
  if echo "${JSON_OUTPUT}" | grep -q "\"${key}\""; then
    log_success "  [PASS] JSON output contains expected key: '${key}'"
    TESTS_PASSED=$(( TESTS_PASSED + 1 ))
  else
    log_error "  [FAIL] JSON output missing key: '${key}'"
    TESTS_FAILED=$(( TESTS_FAILED + 1 ))
  fi
done

echo ""
log_info "Summary for test_health_check.sh: ${TESTS_PASSED}/${TESTS_RUN} passed"
if [[ "${TESTS_FAILED}" -gt 0 ]]; then
  exit 1
fi
exit 0
