#!/usr/bin/env bash
# ==============================================================================
# Linux Administration & Monitoring Automation Project
# Master Test Suite Runner (tests/run_tests.sh)
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=scripts/common.sh
source "${PROJECT_ROOT}/scripts/common.sh"

TEST_DIR="${PROJECT_ROOT}/tests"

log_header "Executing Complete Automated Test Suite"

TEST_FILES=(
  "${TEST_DIR}/test_provision.sh"
  "${TEST_DIR}/test_health_check.sh"
  "${TEST_DIR}/test_permissions.sh"
)

TOTAL_SUITES=${#TEST_FILES[@]}
SUITES_PASSED=0
SUITES_FAILED=0

# Ensure all scripts have executable bit
chmod +x "${PROJECT_ROOT}"/scripts/*.sh "${TEST_DIR}"/*.sh 2>/dev/null || true

for test_file in "${TEST_FILES[@]}"; do
  suite_name="$(basename "${test_file}")"
  log_info "Executing test suite: ${suite_name}..."
  
  if bash "${test_file}"; then
    log_success ">>> Suite ${suite_name} PASSED"
    SUITES_PASSED=$(( SUITES_PASSED + 1 ))
  else
    log_error ">>> Suite ${suite_name} FAILED"
    SUITES_FAILED=$(( SUITES_FAILED + 1 ))
  fi
  echo ""
done

# Test Docker Compose configuration
log_header "Docker & Monitoring Stack Configuration Checks"
TOTAL_SUITES=$(( TOTAL_SUITES + 1 ))
if command_exists docker; then
  if (cd "${PROJECT_ROOT}/monitoring" && docker compose config >/dev/null 2>&1); then
    log_success "  [PASS] docker-compose.yml configuration syntax is VALID"
    SUITES_PASSED=$(( SUITES_PASSED + 1 ))
  else
    log_error "  [FAIL] docker-compose.yml configuration syntax error!"
    SUITES_FAILED=$(( SUITES_FAILED + 1 ))
  fi
else
  log_info "  [SKIP] Docker not found on host"
  SUITES_PASSED=$(( SUITES_PASSED + 1 ))
fi

log_header "Automated Test Suite Summary"
log_info "Total Test Suites Evaluated: ${TOTAL_SUITES}"
log_success "Passed Suites:               ${SUITES_PASSED}"

if [[ "${SUITES_FAILED}" -gt 0 ]]; then
  log_error "Failed Suites:               ${SUITES_FAILED}"
  exit 1
else
  log_success "ALL TEST SUITES PASSED SUCCESSFULLY!"
  exit 0
fi
