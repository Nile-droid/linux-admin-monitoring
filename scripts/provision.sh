#!/usr/bin/env bash
# ==============================================================================
# Linux Administration & Monitoring Automation Project
# Server Provisioning Script (scripts/provision.sh)
# ==============================================================================
# Description:
#   Automates system provisioning, user/group management, directory creation,
#   and permission enforcement with full idempotency and logging.
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/common.sh
source "${SCRIPT_DIR}/common.sh"

# Set up error trap
trap 'trap_error $? $LINENO "$BASH_COMMAND"' ERR

# ------------------------------------------------------------------------------
# Configuration Variables
# ------------------------------------------------------------------------------
CONFIG_DIR="${PROJECT_ROOT}/config"
USERS_CONF="${CONFIG_DIR}/users.conf"
DIRECTORIES_CONF="${CONFIG_DIR}/directories.conf"
DRY_RUN=0
CHECK_ONLY=0

# ------------------------------------------------------------------------------
# Help & Usage Display
# ------------------------------------------------------------------------------
show_help() {
  cat << 'EOF'
Usage: sudo ./scripts/provision.sh [OPTIONS]

Automated Linux Server Provisioning Tool

OPTIONS:
  -h, --help           Show this help message and exit
  -d, --dry-run        Simulate execution without modifying system state
  -c, --check          Verify current system state against configuration files
  --config-dir PATH    Specify an alternate directory containing .conf files

EXAMPLES:
  # Standard execution (requires root/sudo privileges):
  sudo ./scripts/provision.sh

  # Dry-run simulation (does not require root):
  ./scripts/provision.sh --dry-run

  # Check configuration state:
  ./scripts/provision.sh --check

EOF
}

# ------------------------------------------------------------------------------
# Parse Command-Line Arguments
# ------------------------------------------------------------------------------
parse_arguments() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -h|--help)
        show_help
        exit 0
        ;;
      -d|--dry-run)
        DRY_RUN=1
        shift
        ;;
      -c|--check)
        CHECK_ONLY=1
        shift
        ;;
      --config-dir)
        if [[ -n "${2:-}" && -d "$2" ]]; then
          CONFIG_DIR="$2"
          USERS_CONF="${CONFIG_DIR}/users.conf"
          DIRECTORIES_CONF="${CONFIG_DIR}/directories.conf"
          shift 2
        else
          log_error "Missing or invalid directory for --config-dir"
          exit 1
        fi
        ;;
      *)
        log_error "Unknown option: $1"
        show_help
        exit 1
        ;;
    esac
  done
}

# ------------------------------------------------------------------------------
# System Discovery & Inspection
# ------------------------------------------------------------------------------
display_system_info() {
  log_header "1. System Environment Discovery"
  
  local invoking_user
  invoking_user="$(get_invoking_user)"
  local os_info
  os_info="$(get_os_info)"
  local hostname_info
  hostname_info="$(get_hostname)"
  local primary_iface
  primary_iface="$(get_primary_interface)"
  local primary_ip
  primary_ip="$(get_primary_ip)"
  local disk_info
  disk_info="$(get_disk_info)"
  local mem_info
  mem_info="$(get_memory_info)"

  log_info "Invoking User:      ${invoking_user} (EUID: ${EUID})"
  log_info "Operating System:   ${os_info}"
  log_info "Hostname:           ${hostname_info}"
  log_info "Primary Interface:  ${primary_iface}"
  log_info "IP Address:         ${primary_ip}"
  log_info "Disk Usage:         ${disk_info}"
  log_info "Memory Status:      ${mem_info}"

  if is_wsl; then
    log_info "Environment:        WSL2 (Windows Subsystem for Linux)"
  else
    log_info "Environment:        Native Linux / Virtual Machine"
  fi
}

# ------------------------------------------------------------------------------
# Helper: Run command or simulate during Dry-Run
# ------------------------------------------------------------------------------
execute_cmd() {
  local description="$1"
  shift
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    log_info "[DRY-RUN] Would execute: $* (${description})"
  else
    log_debug "Executing: $*"
    "$@"
  fi
}

# ------------------------------------------------------------------------------
# Group & User Provisioning
# ------------------------------------------------------------------------------
provision_groups_and_users() {
  log_header "2. User & Group Management"

  if [[ ! -f "${USERS_CONF}" ]]; then
    log_error "Configuration file not found: ${USERS_CONF}"
    exit 1
  fi

  while IFS= read -r line || [[ -n "${line}" ]]; do
    # Strip leading/trailing whitespace and comments
    line="$(echo "${line}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    [[ -z "${line}" || "${line}" =~ ^# ]] && continue

    IFS=':' read -r username primary_group supp_groups homedir shell_path description <<< "${line}"

    log_info "Processing user definition: '${username}'"

    # 1. Manage Primary Group
    if getent group "${primary_group}" >/dev/null 2>&1; then
      log_info "  -> Primary group '${primary_group}' already exists (GID: $(getent group "${primary_group}" | cut -d: -f3))"
    else
      log_info "  -> Creating primary group '${primary_group}'"
      execute_cmd "Create group ${primary_group}" groupadd "${primary_group}"
    fi

    # 2. Manage Supplementary Groups
    if [[ -n "${supp_groups}" ]]; then
      IFS=',' read -ra extra_groups <<< "${supp_groups}"
      for grp in "${extra_groups[@]}"; do
        grp="$(echo "${grp}" | tr -d ' ')"
        [[ -z "${grp}" ]] && continue
        if getent group "${grp}" >/dev/null 2>&1; then
          log_debug "  -> Supplementary group '${grp}' exists"
        else
          log_info "  -> Creating supplementary group '${grp}'"
          execute_cmd "Create group ${grp}" groupadd "${grp}"
        fi
      done
    fi

    # 3. Manage User Account
    if id -u "${username}" >/dev/null 2>&1; then
      log_info "  -> User '${username}' already exists (UID: $(id -u "${username}"), GID: $(id -g "${username}"))"
      
      # Update supplementary groups if requested
      if [[ -n "${supp_groups}" ]]; then
        log_info "  -> Updating supplementary groups for '${username}' (${supp_groups})"
        execute_cmd "Update groups for ${username}" usermod -aG "${supp_groups}" "${username}"
      fi
    else
      log_info "  -> Creating user '${username}' (Home: ${homedir}, Shell: ${shell_path})"
      execute_cmd "Create user ${username}" \
        useradd -m -d "${homedir}" -s "${shell_path}" -g "${primary_group}" -c "${description}" "${username}"

      if [[ -n "${supp_groups}" ]]; then
        log_info "  -> Assigning supplementary groups: ${supp_groups}"
        execute_cmd "Add ${username} to groups ${supp_groups}" usermod -aG "${supp_groups}" "${username}"
      fi

      # Set secure default permissions on user home directory (0750)
      if [[ "${DRY_RUN}" -eq 0 && -d "${homedir}" ]]; then
        chmod 0750 "${homedir}"
        chown "${username}:${primary_group}" "${homedir}"
      fi
    fi
  done < "${USERS_CONF}"
}

# ------------------------------------------------------------------------------
# Directory & Permission Provisioning
# ------------------------------------------------------------------------------
provision_directories() {
  log_header "3. Directory & Permission Management"

  if [[ ! -f "${DIRECTORIES_CONF}" ]]; then
    log_error "Configuration file not found: ${DIRECTORIES_CONF}"
    exit 1
  fi

  while IFS= read -r line || [[ -n "${line}" ]]; do
    line="$(echo "${line}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    [[ -z "${line}" || "${line}" =~ ^# ]] && continue

    IFS=':' read -r dir_path target_owner target_group target_perms description <<< "${line}"

    log_info "Processing directory: '${dir_path}' (${description})"

    # 1. Create directory if missing
    if [[ -d "${dir_path}" ]]; then
      log_info "  -> Directory '${dir_path}' exists"
    else
      log_info "  -> Creating directory '${dir_path}'"
      execute_cmd "Create directory ${dir_path}" mkdir -p "${dir_path}"
    fi

    # 2. Configure Ownership
    if [[ "${DRY_RUN}" -eq 0 && -d "${dir_path}" ]]; then
      local current_owner current_group
      current_owner="$(stat -c '%U' "${dir_path}" 2>/dev/null || echo 'unknown')"
      current_group="$(stat -c '%G' "${dir_path}" 2>/dev/null || echo 'unknown')"

      if [[ "${current_owner}" != "${target_owner}" || "${current_group}" != "${target_group}" ]]; then
        log_info "  -> Updating ownership to ${target_owner}:${target_group} (was ${current_owner}:${current_group})"
        chown "${target_owner}:${target_group}" "${dir_path}"
      else
        log_info "  -> Ownership is already ${target_owner}:${target_group}"
      fi

      # 3. Configure Permissions
      local current_perms
      current_perms="$(stat -c '%a' "${dir_path}" 2>/dev/null || echo '000')"
      if [[ "${current_perms}" != "${target_perms}" ]]; then
        log_info "  -> Setting permissions to ${target_perms} (was ${current_perms})"
        chmod "${target_perms}" "${dir_path}"
      else
        log_info "  -> Permissions are already ${target_perms}"
      fi
    else
      execute_cmd "Set ownership of ${dir_path} to ${target_owner}:${target_group}" chown "${target_owner}:${target_group}" "${dir_path}"
      execute_cmd "Set permissions of ${dir_path} to ${target_perms}" chmod "${target_perms}" "${dir_path}"
    fi
  done < "${DIRECTORIES_CONF}"
}

# ------------------------------------------------------------------------------
# System State Verification & Validation
# ------------------------------------------------------------------------------
validate_configuration() {
  log_header "4. Provisioning Verification & Sanity Checks"
  local errors=0

  # Validate Users
  log_info "Validating configured users:"
  while IFS= read -r line || [[ -n "${line}" ]]; do
    line="$(echo "${line}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    [[ -z "${line}" || "${line}" =~ ^# ]] && continue

    IFS=':' read -r username primary_group supp_groups homedir _ _ <<< "${line}"

    if id -u "${username}" >/dev/null 2>&1; then
      local user_uid user_gid user_groups
      user_uid="$(id -u "${username}")"
      user_gid="$(id -g "${username}")"
      user_groups="$(id -Gn "${username}")"
      log_success "  [PASS] User '${username}' exists (UID=${user_uid}, GID=${user_gid}, Groups=[${user_groups}])"
    else
      log_error "  [FAIL] User '${username}' does not exist!"
      ((errors++))
    fi

    if [[ -d "${homedir}" ]]; then
      local home_perms
      home_perms="$(stat -c '%a' "${homedir}" 2>/dev/null || echo 'unknown')"
      log_success "  [PASS] Home directory '${homedir}' exists (Perms=${home_perms})"
    else
      log_warn "  [WARN] Home directory '${homedir}' does not exist!"
    fi
  done < "${USERS_CONF}"

  # Validate Directories
  log_info "Validating configured directories:"
  while IFS= read -r line || [[ -n "${line}" ]]; do
    line="$(echo "${line}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    [[ -z "${line}" || "${line}" =~ ^# ]] && continue

    IFS=':' read -r dir_path target_owner target_group target_perms _ <<< "${line}"

    if [[ -d "${dir_path}" ]]; then
      local actual_owner actual_group actual_perms
      actual_owner="$(stat -c '%U' "${dir_path}")"
      actual_group="$(stat -c '%G' "${dir_path}")"
      actual_perms="$(stat -c '%a' "${dir_path}")"

      if [[ "${actual_owner}" == "${target_owner}" && "${actual_group}" == "${target_group}" && "${actual_perms}" == "${target_perms}" ]]; then
        log_success "  [PASS] Directory '${dir_path}' configured correctly (${actual_owner}:${actual_group}, ${actual_perms})"
      else
        log_error "  [FAIL] Directory '${dir_path}' mismatch: Expected ${target_owner}:${target_group} (${target_perms}), Got ${actual_owner}:${actual_group} (${actual_perms})"
        ((errors++))
      fi
    else
      log_error "  [FAIL] Directory '${dir_path}' is missing!"
      ((errors++))
    fi
  done < "${DIRECTORIES_CONF}"

  if [[ "${errors}" -eq 0 ]]; then
    log_success "All system provisioning verification checks passed successfully!"
    return 0
  else
    log_error "Provisioning validation encountered ${errors} error(s)."
    return 1
  fi
}

# ------------------------------------------------------------------------------
# Main Entry Point
# ------------------------------------------------------------------------------
main() {
  parse_arguments "$@"

  log_header "Linux Server Provisioning & Configuration Automation"
  log_info "Starting execution at $(date)"

  if [[ "${CHECK_ONLY}" -eq 1 ]]; then
    display_system_info
    validate_configuration
    exit $?
  fi

  if [[ "${DRY_RUN}" -eq 1 ]]; then
    log_warn "Running in DRY-RUN mode. No changes will be made to the system."
  else
    require_root "$@"
  fi

  display_system_info
  provision_groups_and_users
  provision_directories

  if [[ "${DRY_RUN}" -eq 0 ]]; then
    validate_configuration
  fi

  log_success "Provisioning script execution completed successfully."
}

main "$@"
