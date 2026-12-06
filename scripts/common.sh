#!/usr/bin/env bash
# ==============================================================================
# Linux Administration & Monitoring Automation Project
# Common Utility Library (scripts/common.sh)
# ==============================================================================
# Description:
#   Shared functions for structured logging, error handling, environment
#   detection, privilege checks, and system introspection.
# ==============================================================================

# Enable strict mode:
#   -e: Exit immediately if a command exits with a non-zero status.
#   -u: Treat unset variables as an error.
#   -o pipefail: Return status of the last command that returned non-zero in a pipe.
set -euo pipefail

# ------------------------------------------------------------------------------
# Color Definitions (ANSI Escape Codes)
# ------------------------------------------------------------------------------
if [[ -t 1 ]]; then
  COLOR_RESET='\033[0m'
  COLOR_BOLD='\033[1m'
  COLOR_GREEN='\033[0;32m'
  COLOR_YELLOW='\033[0;33m'
  COLOR_RED='\033[0;31m'
  COLOR_BLUE='\033[0;34m'
  COLOR_CYAN='\033[0;36m'
  COLOR_MAGENTA='\033[0;35m'
else
  COLOR_RESET=''
  COLOR_BOLD=''
  COLOR_GREEN=''
  COLOR_YELLOW=''
  COLOR_RED=''
  COLOR_BLUE=''
  COLOR_CYAN=''
  COLOR_MAGENTA=''
fi

# ------------------------------------------------------------------------------
# Global Variables & Defaults
# ------------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
LOG_DIR="${PROJECT_ROOT}/logs"
LOG_FILE="${LOG_DIR}/system.log"

# Ensure the project logs directory exists
mkdir -p "${LOG_DIR}" 2>/dev/null || true

# ------------------------------------------------------------------------------
# Logging Functions
# ------------------------------------------------------------------------------
# Format: YYYY-MM-DD HH:MM:SS [LEVEL] Message
_log() {
  local level="$1"
  local color="$2"
  shift 2
  local message="$*"
  local timestamp
  timestamp="$(date '+%Y-%m-%d %H:%M:%S')"

  # Format for terminal output (with colors)
  printf "${color}%s [%-5s] %s${COLOR_RESET}\n" "${timestamp}" "${level}" "${message}"

  # Format for log file (plain text without ANSI codes)
  if [[ -w "${LOG_DIR}" || -w "${LOG_FILE}" || -d "${LOG_DIR}" ]]; then
    printf "%s [%-5s] %s\n" "${timestamp}" "${level}" "${message}" >> "${LOG_FILE}" 2>/dev/null || true
  fi
}

log_info() {
  _log "INFO" "${COLOR_GREEN}" "$*"
}

log_warn() {
  _log "WARN" "${COLOR_YELLOW}" "$*"
}

log_error() {
  _log "ERROR" "${COLOR_RED}" "$*" >&2
}

log_success() {
  _log "SUCCESS" "${COLOR_CYAN}" "$*"
}

log_debug() {
  if [[ "${DEBUG:-0}" == "1" ]]; then
    _log "DEBUG" "${COLOR_MAGENTA}" "$*"
  fi
}

log_header() {
  local title="$*"
  local line="================================================================================"
  printf "\n%b%s\n %s\n%s%b\n" "${COLOR_BOLD}${COLOR_BLUE}" "${line}" "${title}" "${line}" "${COLOR_RESET}"
  if [[ -w "${LOG_DIR}" || -w "${LOG_FILE}" || -d "${LOG_DIR}" ]]; then
    printf "\n=== %s ===\n" "${title}" >> "${LOG_FILE}" 2>/dev/null || true
  fi
}

# ------------------------------------------------------------------------------
# Error Handling & Trap
# ------------------------------------------------------------------------------
trap_error() {
  local exit_code="$1"
  local line_no="$2"
  local command="$3"
  log_error "Command '${command}' failed at line ${line_no} with exit code ${exit_code}"
}

# ------------------------------------------------------------------------------
# Privilege & User Verification
# ------------------------------------------------------------------------------
# Verify if the script is executed with root privileges
require_root() {
  if [[ "${EUID}" -ne 0 ]]; then
    log_error "This script requires administrative privileges (root / sudo)."
    log_info "Please run: sudo $0 $*"
    exit 1
  fi
}

# Check if currently running as root
is_root() {
  [[ "${EUID}" -eq 0 ]]
}

# Detect the real invoking user (even when running under sudo)
get_invoking_user() {
  if [[ -n "${SUDO_USER:-}" ]]; then
    echo "${SUDO_USER}"
  else
    echo "${USER:-$(whoami)}"
  fi
}

# ------------------------------------------------------------------------------
# Environment & System Introspection
# ------------------------------------------------------------------------------
# Detect OS distribution name and version
get_os_info() {
  if [[ -f /etc/os-release ]]; then
    # shellcheck source=/dev/null
    . /etc/os-release
    echo "${NAME:-Linux} ${VERSION_ID:-Unknown} (${VERSION_CODENAME:-Unknown})"
  else
    uname -s
  fi
}

# Check if the current system is running in WSL (Windows Subsystem for Linux)
is_wsl() {
  if [[ -n "${WSL_DISTRO_NAME:-}" ]] || [[ -f /proc/version && "$(cat /proc/version)" =~ [Mm]icrosoft ]]; then
    return 0
  fi
  return 1
}

# Retrieve system hostname
get_hostname() {
  hostname 2>/dev/null || uname -n
}

# Retrieve primary network interface
get_primary_interface() {
  ip route show default 2>/dev/null | awk '/default/ {print $5}' | head -n1 || echo "unknown"
}

# Retrieve primary IP address
get_primary_ip() {
  local iface
  iface="$(get_primary_interface)"
  if [[ "${iface}" != "unknown" && -n "${iface}" ]]; then
    ip -4 addr show dev "${iface}" 2>/dev/null | awk '/inet / {print $2}' | cut -d/ -f1 | head -n1 || echo "127.0.0.1"
  else
    hostname -I 2>/dev/null | awk '{print $1}' || echo "127.0.0.1"
  fi
}

# Retrieve total and free memory in megabytes
get_memory_info() {
  if command -v free >/dev/null 2>&1; then
    free -m | awk '/Mem:/ {printf "Total: %s MB | Used: %s MB | Free: %s MB | Available: %s MB", $2, $3, $4, $7}'
  else
    echo "Memory info unavailable (free command not found)"
  fi
}

# Retrieve root filesystem disk usage
get_disk_info() {
  if command -v df >/dev/null 2>&1; then
    df -h / | awk 'NR==2 {printf "Filesystem: %s | Size: %s | Used: %s (%s) | Avail: %s", $1, $2, $3, $5, $4}'
  else
    echo "Disk info unavailable (df command not found)"
  fi
}

# Check if a command exists on the system
command_exists() {
  command -v "$1" >/dev/null 2>&1
}
