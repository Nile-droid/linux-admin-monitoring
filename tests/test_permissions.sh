#!/usr/bin/env bash
# ==============================================================================
# Linux Administration & Monitoring Automation Project
# File Permissions & Security Test Suite (tests/test_permissions.sh)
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

log_header "Running Permissions & Security Tests (test_permissions.sh)"

# Test 1: Validate Shell Script Execution Permissions
for sh_file in "${PROJECT_ROOT}"/scripts/*.sh; do
  assert_command_success "Script is executable: $(basename "${sh_file}")" test -x "${sh_file}"
done

# Test 2: Test SGID (Set-GID) Bit Semantics on Collaborative Directories
TESTS_RUN=$(( TESTS_RUN + 1 ))
TEST_SANDBOX="$(mktemp -d /tmp/perm_test.XXXXXX)"
TEST_SGID_DIR="${TEST_SANDBOX}/shared_sgid"
mkdir -p "${TEST_SGID_DIR}"
chmod 2775 "${TEST_SGID_DIR}"

PERM_OCTAL="$(stat -c '%a' "${TEST_SGID_DIR}")"
if [[ "${PERM_OCTAL}" == "2775" ]]; then
  log_success "  [PASS] SGID directory correctly retains special 2775 permission mode"
  TESTS_PASSED=$(( TESTS_PASSED + 1 ))
else
  log_error "  [FAIL] SGID directory permission mismatch (Got: ${PERM_OCTAL}, Expected: 2775)"
  TESTS_FAILED=$(( TESTS_FAILED + 1 ))
fi

# Test 3: Test SGID Group Inheritance on New Files
TESTS_RUN=$(( TESTS_RUN + 1 ))
touch "${TEST_SGID_DIR}/test_artifact.txt"
PARENT_GID="$(stat -c '%g' "${TEST_SGID_DIR}")"
FILE_GID="$(stat -c '%g' "${TEST_SGID_DIR}/test_artifact.txt")"

if [[ "${PARENT_GID}" == "${FILE_GID}" ]]; then
  log_success "  [PASS] New file created inside SGID directory automatically inherited parent group (GID: ${FILE_GID})"
  TESTS_PASSED=$(( TESTS_PASSED + 1 ))
else
  log_error "  [FAIL] File failed to inherit SGID group! (Parent GID: ${PARENT_GID}, File GID: ${FILE_GID})"
  TESTS_FAILED=$(( TESTS_FAILED + 1 ))
fi
rm -rf "${TEST_SANDBOX}"

# Test 4: SSH Key Permissions Standard Checks
TESTS_RUN=$(( TESTS_RUN + 1 ))
TEST_SSH_DIR="$(mktemp -d /tmp/ssh_test.XXXXXX)"
mkdir -p "${TEST_SSH_DIR}/.ssh"
touch "${TEST_SSH_DIR}/.ssh/authorized_keys"
chmod 0700 "${TEST_SSH_DIR}/.ssh"
chmod 0600 "${TEST_SSH_DIR}/.ssh/authorized_keys"

DIR_PERM="$(stat -c '%a' "${TEST_SSH_DIR}/.ssh")"
KEY_PERM="$(stat -c '%a' "${TEST_SSH_DIR}/.ssh/authorized_keys")"

if [[ "${DIR_PERM}" == "700" && "${KEY_PERM}" == "600" ]]; then
  log_success "  [PASS] SSH ~/.ssh directory (0700) and authorized_keys (0600) permission rules validated"
  TESTS_PASSED=$(( TESTS_PASSED + 1 ))
else
  log_error "  [FAIL] SSH permission rule mismatch (Dir: ${DIR_PERM}, Keys: ${KEY_PERM})"
  TESTS_FAILED=$(( TESTS_FAILED + 1 ))
fi
rm -rf "${TEST_SSH_DIR}"

# Test 5: Validate sensitive files exclusions in backup script
TESTS_RUN=$(( TESTS_RUN + 1 ))
if grep -q "id_ed25519" "${PROJECT_ROOT}/scripts/backup.sh" && grep -q "id_rsa" "${PROJECT_ROOT}/scripts/backup.sh"; then
  log_success "  [PASS] backup.sh explicitly excludes SSH private keys from archives"
  TESTS_PASSED=$(( TESTS_PASSED + 1 ))
else
  log_error "  [FAIL] backup.sh does not appear to protect private SSH keys!"
  TESTS_FAILED=$(( TESTS_FAILED + 1 ))
fi

echo ""
log_info "Summary for test_permissions.sh: ${TESTS_PASSED}/${TESTS_RUN} passed"
if [[ "${TESTS_FAILED}" -gt 0 ]]; then
  exit 1
fi
exit 0
