#!/usr/bin/env bash
# ==============================================================================
# Linux Administration & Monitoring Automation Project
# Automated Configuration & Asset Backup Tool (scripts/backup.sh)
# ==============================================================================
# Description:
#   Creates timestamped, compressed tar archives of system configurations,
#   monitoring definitions, and automation scripts with checksum verification,
#   strict secret exclusion, and retention rotation.
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/common.sh
source "${SCRIPT_DIR}/common.sh"

trap 'trap_error $? $LINENO "$BASH_COMMAND"' ERR

# ------------------------------------------------------------------------------
# Default Settings
# ------------------------------------------------------------------------------
DEFAULT_BACKUP_DIR="${PROJECT_ROOT}/backups"
BACKUP_DIR="${DEFAULT_BACKUP_DIR}"
RETENTION_COUNT=5
DRY_RUN=0
VERIFY_FILE=""

# Directories and files to include in the backup
SOURCE_ITEMS=(
  "config"
  "monitoring"
  "scripts"
  "docs"
  "tests"
  ".github"
  "Makefile"
  "README.md"
  "LICENSE"
  ".editorconfig"
)

# ------------------------------------------------------------------------------
# Help & Usage
# ------------------------------------------------------------------------------
show_help() {
  cat << 'EOF'
Usage: ./scripts/backup.sh [OPTIONS]

Automated Server Configuration Backup Tool

OPTIONS:
  -h, --help               Show this help message and exit
  -d, --dry-run            Simulate backup execution without creating files
  --dest PATH              Custom destination directory for backup archives
  --retention NUM          Number of recent backups to retain (default: 5)
  --verify ARCHIVE_PATH    Verify the integrity and checksum of an existing archive

EXAMPLES:
  # Standard backup to ./backups/ directory:
  ./scripts/backup.sh

  # Backup to custom directory with 10 retention limit:
  ./scripts/backup.sh --dest /opt/linux-admin-monitoring/backups --retention 10

  # Verify an existing backup archive:
  ./scripts/backup.sh --verify backups/backup-2026-08-30-200000.tar.gz
EOF
}

# ------------------------------------------------------------------------------
# Parse Arguments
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
      --dest)
        if [[ -n "${2:-}" ]]; then
          BACKUP_DIR="$2"
          shift 2
        else
          log_error "Missing path for --dest"
          exit 1
        fi
        ;;
      --retention)
        if [[ -n "${2:-}" && "$2" =~ ^[0-9]+$ ]]; then
          RETENTION_COUNT="$2"
          shift 2
        else
          log_error "Invalid number for --retention"
          exit 1
        fi
        ;;
      --verify)
        if [[ -n "${2:-}" && -f "$2" ]]; then
          VERIFY_FILE="$2"
          shift 2
        else
          log_error "Missing or non-existent file for --verify"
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
# Verify Existing Backup Archive
# ------------------------------------------------------------------------------
verify_archive() {
  local archive_path="$1"
  log_header "Verifying Backup Archive: ${archive_path}"

  if [[ ! -f "${archive_path}" ]]; then
    log_error "File does not exist: ${archive_path}"
    return 1
  fi

  # Check tar integrity
  log_info "Testing tar archive decompression and structure..."
  if tar -tzf "${archive_path}" >/dev/null 2>&1; then
    log_success "Tar archive integrity check PASSED."
  else
    log_error "Tar archive is corrupted or invalid!"
    return 1
  fi

  # Check SHA256 checksum file if present
  local archive_dir archive_file checksum_file
  archive_dir="$(dirname "${archive_path}")"
  archive_file="$(basename "${archive_path}")"
  checksum_file="${archive_path}.sha256"

  if [[ -f "${checksum_file}" ]]; then
    log_info "Verifying SHA256 checksum..."
    if command_exists sha256sum; then
      if (cd "${archive_dir}" && sha256sum -c "${archive_file}.sha256" >/dev/null 2>&1); then
        log_success "SHA256 checksum verification PASSED."
      else
        log_error "SHA256 checksum MISMATCH!"
        return 1
      fi
    fi
  else
    log_warn "No accompanying .sha256 checksum file found."
  fi

  local file_size
  file_size="$(du -h "${archive_path}" | cut -f1)"
  log_info "Archive Size: ${file_size}"
  return 0
}

# ------------------------------------------------------------------------------
# Create Backup
# ------------------------------------------------------------------------------
create_backup() {
  log_header "Starting Automated Backup"

  local timestamp
  timestamp="$(date '+%Y-%m-%d-%H%M%S')"
  local archive_name="backup-${timestamp}.tar.gz"
  local target_file="${BACKUP_DIR}/${archive_name}"
  local checksum_file="${target_file}.sha256"

  log_info "Destination Directory: ${BACKUP_DIR}"
  log_info "Target Archive Name:   ${archive_name}"

  # 1. Ensure target directory exists
  if [[ "${DRY_RUN}" -eq 0 ]]; then
    mkdir -p "${BACKUP_DIR}"
  else
    log_info "[DRY-RUN] Would create directory: ${BACKUP_DIR}"
  fi

  # 2. Filter existing source items
  local valid_items=()
  for item in "${SOURCE_ITEMS[@]}"; do
    if [[ -e "${PROJECT_ROOT}/${item}" ]]; then
      valid_items+=("${item}")
      log_debug "  Including item: ${item}"
    fi
  done

  if [[ ${#valid_items[@]} -eq 0 ]]; then
    log_error "No valid source items found to back up in ${PROJECT_ROOT}!"
    exit 1
  fi

  log_info "Packaging ${#valid_items[@]} source component(s)..."

  # 3. Create the Tar Archive with Secret & Sensitive Exclusions
  # Excludes: .git, logs, private keys (id_rsa, id_ed25519, *.pem, *.key), .env
  local tar_cmd=(
    tar -czf "${target_file}"
    -C "${PROJECT_ROOT}"
    --exclude=".git"
    --exclude="*.git*"
    --exclude="logs/*.log"
    --exclude="*id_rsa*"
    --exclude="*id_ed25519*"
    --exclude="*.pem"
    --exclude="*.key"
    --exclude=".env"
    "${valid_items[@]}"
  )

  if [[ "${DRY_RUN}" -eq 1 ]]; then
    log_info "[DRY-RUN] Would execute: ${tar_cmd[*]}"
  else
    "${tar_cmd[@]}"
    log_success "Backup archive created: ${target_file}"

    # 4. Generate SHA256 Checksum
    if command_exists sha256sum; then
      (cd "${BACKUP_DIR}" && sha256sum "${archive_name}" > "${archive_name}.sha256")
      log_success "Generated checksum: ${checksum_file}"
    fi

    # 5. Validate the newly created archive
    verify_archive "${target_file}"
  fi

  # 6. Apply Retention Policy (Prune old backups)
  apply_retention
}

# ------------------------------------------------------------------------------
# Retention Policy (Keep only latest N backups)
# ------------------------------------------------------------------------------
apply_retention() {
  log_info "Checking backup retention policy (Limit: Keep last ${RETENTION_COUNT} backups)..."

  if [[ ! -d "${BACKUP_DIR}" ]]; then
    return 0
  fi

  # Find all backup archives sorted by modification time (oldest first)
  local archives=()
  while IFS= read -r f; do
    [[ -n "${f}" ]] && archives+=("${f}")
  done < <(find "${BACKUP_DIR}" -maxdepth 1 -name "backup-*.tar.gz" -type f | sort)

  local total_count="${#archives[@]}"
  log_info "Current total backups in ${BACKUP_DIR}: ${total_count}"

  if [[ "${total_count}" -gt "${RETENTION_COUNT}" ]]; then
    local delete_count=$(( total_count - RETENTION_COUNT ))
    log_info "Purging ${delete_count} expired backup(s)..."

    for (( i=0; i<delete_count; i++ )); do
      local old_archive="${archives[i]}"
      local old_checksum="${old_archive}.sha256"

      if [[ "${DRY_RUN}" -eq 1 ]]; then
        log_info "[DRY-RUN] Would remove expired backup: ${old_archive}"
      else
        log_info "Removing expired backup: ${old_archive}"
        rm -f "${old_archive}" "${old_checksum}"
      fi
    done
    log_success "Retention policy applied successfully."
  else
    log_info "No backup pruning needed."
  fi
}

# ------------------------------------------------------------------------------
# Main
# ------------------------------------------------------------------------------
main() {
  parse_arguments "$@"

  if [[ -n "${VERIFY_FILE}" ]]; then
    verify_archive "${VERIFY_FILE}"
    exit $?
  fi

  create_backup
}

main "$@"
