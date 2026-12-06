#!/usr/bin/env bash
# ==============================================================================
# Linux Administration & Monitoring Automation Project
# Provisioning Test Suite (tests/test_provision.sh)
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

log_header "Running Provisioning Tests (test_provision.sh)"

# Test 1: Bash Syntax Validation
assert_command_success "Syntax check: scripts/common.sh" bash -n "${PROJECT_ROOT}/scripts/common.sh"
assert_command_success "Syntax check: scripts/provision.sh" bash -n "${PROJECT_ROOT}/scripts/provision.sh"

# Test 2: Configuration Files Existence
assert_command_success "Config file exists: config/users.conf" test -f "${PROJECT_ROOT}/config/users.conf"
assert_command_success "Config file exists: config/directories.conf" test -f "${PROJECT_ROOT}/config/directories.conf"

# Test 3: Users Configuration Parsing
TESTS_RUN=$(( TESTS_RUN + 1 ))
USERS_CONF_LINES="$(grep -v '^#' "${PROJECT_ROOT}/config/users.conf" | grep -c -v '^[[:space:]]*$')"
if [[ "${USERS_CONF_LINES}" -ge 3 ]]; then
  log_success "  [PASS] config/users.conf contains valid definitions (${USERS_CONF_LINES} users defined)"
  TESTS_PASSED=$(( TESTS_PASSED + 1 ))
else
  log_error "  [FAIL] config/users.conf has fewer than 3 users defined!"
  TESTS_FAILED=$(( TESTS_FAILED + 1 ))
fi

# Test 4: Provision CLI Help Flag
assert_command_success "provision.sh --help flag returns code 0" "${PROJECT_ROOT}/scripts/provision.sh" --help

# Test 5: Provision CLI Dry-Run Flag
assert_command_success "provision.sh --dry-run flag executes successfully" "${PROJECT_ROOT}/scripts/provision.sh" --dry-run

# Test 6: Check for Required Groups in config/users.conf
for grp in "sysadmins" "developers" "auditors"; do
  TESTS_RUN=$(( TESTS_RUN + 1 ))
  if grep -q "${grp}" "${PROJECT_ROOT}/config/users.conf"; then
    log_success "  [PASS] Target group '${grp}' defined in config"
    TESTS_PASSED=$(( TESTS_PASSED + 1 ))
  else
    log_error "  [FAIL] Target group '${grp}' missing from config"
    TESTS_FAILED=$(( TESTS_FAILED + 1 ))
  fi
done

echo ""
log_info "Summary for test_provision.sh: ${TESTS_PASSED}/${TESTS_RUN} passed"
if [[ "${TESTS_FAILED}" -gt 0 ]]; then
  exit 1
fi
exit 0
