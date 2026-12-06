#!/usr/bin/env bash
# ==============================================================================
# Linux Administration & Monitoring Automation Project
# SSH Server Configuration & Key-Based Authentication Setup (scripts/ssh-setup.sh)
# ==============================================================================
# Description:
#   Manages OpenSSH server installation, security hardening, key-based
#   authentication setup, and service health checks with WSL2 compatibility.
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/common.sh
source "${SCRIPT_DIR}/common.sh"

trap 'trap_error $? $LINENO "$BASH_COMMAND"' ERR

# ------------------------------------------------------------------------------
# Default Settings
# ------------------------------------------------------------------------------
SSH_PORT=22
SSHD_HARDENING_CONF="/etc/ssh/sshd_config.d/99-security-hardening.conf"
DRY_RUN=0
CHECK_ONLY=0
GEN_INSTRUCTIONS=0

# ------------------------------------------------------------------------------
# Help & Usage
# ------------------------------------------------------------------------------
show_help() {
  cat << 'EOF'
Usage: sudo ./scripts/ssh-setup.sh [OPTIONS]

OpenSSH Server Hardening & Key Authentication Setup

OPTIONS:
  -h, --help               Show this help message and exit
  -c, --check              Check current SSH server status and configuration
  -d, --dry-run            Simulate operations without making changes
  --key-instructions       Display step-by-step ED25519 key generation instructions

EXAMPLES:
  # Check SSH status:
  ./scripts/ssh-setup.sh --check

  # Provision and harden SSH server (requires sudo):
  sudo ./scripts/ssh-setup.sh

  # View key generation guide:
  ./scripts/ssh-setup.sh --key-instructions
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
      -c|--check)
        CHECK_ONLY=1
        shift
        ;;
      -d|--dry-run)
        DRY_RUN=1
        shift
        ;;
      --key-instructions)
        GEN_INSTRUCTIONS=1
        shift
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
# Display SSH Key Generation Instructions
# ------------------------------------------------------------------------------
show_key_instructions() {
  log_header "SSH Key-Based Authentication Guide (ED25519)"
  cat << 'EOF'

1. GENERATING YOUR SECURE SSH KEY PAIR (On your client machine / Windows PowerShell or terminal):
   ssh-keygen -t ed25519 -C "admin@linux-server" -f ~/.ssh/id_ed25519

   Explanation of flags:
     -t ed25519 : Modern elliptic curve cryptography (faster, shorter, more secure than RSA)
     -C "..."   : Comment to identify the key owner
     -f "..."   : Target file path

2. KEY PAIR ANATOMY:
   - Private Key (~/.ssh/id_ed25519)     : SECRET. Never share or commit to Git. (chmod 600)
   - Public Key  (~/.ssh/id_ed25519.pub) : Safe to share. Appended to remote server's authorized_keys.

3. COPYING PUBLIC KEY TO SERVER:
   # Option A (Standard Linux):
   ssh-copy-id -i ~/.ssh/id_ed25519.pub linuxadmin@<server-ip>

   # Option B (Manual):
   cat ~/.ssh/id_ed25519.pub | ssh linuxadmin@<server-ip> "mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"

4. CONNECTING TO THE SERVER:
   ssh -i ~/.ssh/id_ed25519 linuxadmin@localhost -p 22

EOF
}

# ------------------------------------------------------------------------------
# Check SSH Installation & Status
# ------------------------------------------------------------------------------
check_ssh_status() {
  log_header "OpenSSH Status & Configuration Inspection"

  # 1. Check if OpenSSH server package is installed
  if command_exists sshd; then
    local sshd_version
    sshd_version="$(sshd -V 2>&1 | head -n1 || echo 'OpenSSH Server')"
    log_success "OpenSSH Server is installed: ${sshd_version}"
  else
    log_warn "OpenSSH Server is NOT installed on this system."
    return 1
  fi

  # 2. Test sshd configuration syntax (host keys are root-only)
  if is_root || sudo -n true 2>/dev/null; then
    if (if is_root; then sshd -t; else sudo sshd -t; fi) >/dev/null 2>&1; then
      log_success "sshd configuration syntax test passed (/etc/ssh/sshd_config is valid)."
    else
      log_error "sshd configuration syntax error detected!"
    fi
  else
    log_info "sshd syntax check: Root privileges needed to read /etc/ssh/ssh_host_*_key (run with sudo for full test)."
  fi

  # 3. Check service status
  if command_exists systemctl && systemctl is-system-running >/dev/null 2>&1; then
    if systemctl is-active --quiet ssh || systemctl is-active --quiet sshd; then
      log_success "SSH service is currently ACTIVE (running via systemd)."
    else
      log_warn "SSH service is INACTIVE (systemd)."
    fi
  elif command_exists service; then
    if service ssh status >/dev/null 2>&1; then
      log_success "SSH service is currently ACTIVE (running via service/init)."
    else
      log_warn "SSH service is INACTIVE (service/init)."
    fi
  fi

  # 4. Check listening port
  if command_exists ss; then
    if ss -tuln | grep -q ":${SSH_PORT} "; then
      log_success "Port ${SSH_PORT} is actively LISTENING for incoming SSH connections."
    else
      log_warn "Port ${SSH_PORT} is not currently listening."
    fi
  fi

  # 5. WSL2 Specific Environment Notice
  if is_wsl; then
    log_info "WSL2 Notice: In WSL2, SSH is bound to the Linux guest network."
    log_info "To connect from Windows Host PowerShell: ssh linuxadmin@localhost -p ${SSH_PORT}"
  fi
}

# ------------------------------------------------------------------------------
# Install & Configure OpenSSH Server
# ------------------------------------------------------------------------------
provision_ssh() {
  log_header "Provisioning OpenSSH Server"

  # Step 1: Install openssh-server if absent
  if ! command_exists sshd; then
    log_info "Installing openssh-server package via apt..."
    if [[ "${DRY_RUN}" -eq 1 ]]; then
      log_info "[DRY-RUN] Would execute: apt-get update && apt-get install -y openssh-server"
    else
      export DEBIAN_FRONTEND=noninteractive
      apt-get update -qq
      apt-get install -y -qq openssh-server
      log_success "OpenSSH Server installed successfully."
    fi
  else
    log_info "OpenSSH Server is already installed."
  fi

  # Step 2: Ensure SSH directories exist
  if [[ "${DRY_RUN}" -eq 0 ]]; then
    mkdir -p /var/run/sshd
    chmod 0755 /var/run/sshd
    mkdir -p /etc/ssh/sshd_config.d
  fi

  # Step 3: Configure Hardened SSH Settings
  log_info "Applying SSH security hardening configuration..."
  local hardening_config="
# ==============================================================================
# Security Hardening Configuration for OpenSSH Server
# Generated by Linux Administration Automation Project
# ==============================================================================
Port ${SSH_PORT}
Protocol 2
PermitRootLogin no
MaxAuthTries 3
PubkeyAuthentication yes
PasswordAuthentication yes
PermitEmptyPasswords no
X11Forwarding no
AllowAgentForwarding no
ClientAliveInterval 300
ClientAliveCountMax 2
LoginGraceTime 60
"

  if [[ "${DRY_RUN}" -eq 1 ]]; then
    log_info "[DRY-RUN] Would write hardening directives to ${SSHD_HARDENING_CONF}"
  else
    echo "${hardening_config}" > "${SSHD_HARDENING_CONF}"
    chmod 0644 "${SSHD_HARDENING_CONF}"
    log_success "Hardening configuration written to ${SSHD_HARDENING_CONF}"
  fi

  # Step 4: Validate Configuration Syntax
  if [[ "${DRY_RUN}" -eq 0 ]]; then
    if sshd -t; then
      log_success "Configuration syntax validated with 'sshd -t'."
    else
      log_error "SSH configuration syntax test failed! Reverting hardening drop-in..."
      rm -f "${SSHD_HARDENING_CONF}"
      exit 1
    fi
  fi

  # Step 5: Start / Restart SSH Service
  log_info "Starting / Restarting SSH service..."
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    log_info "[DRY-RUN] Would start SSH service via service or systemctl"
  else
    if command_exists systemctl && systemctl is-system-running >/dev/null 2>&1; then
      systemctl enable ssh >/dev/null 2>&1 || true
      systemctl restart ssh || systemctl restart sshd
      log_success "SSH service enabled and started via systemd."
    elif command_exists service; then
      service ssh restart || service ssh start
      log_success "SSH service started via service manager."
    fi
  fi

  # Step 6: Ensure User .ssh Permissions
  log_info "Verifying ~/.ssh directory structures for configured users..."
  local users=("linuxadmin" "devuser" "audituser")
  for u in "${users[@]}"; do
    if id -u "${u}" >/dev/null 2>&1; then
      local user_home
      user_home="$(eval echo "~${u}")"
      if [[ "${DRY_RUN}" -eq 0 ]]; then
        mkdir -p "${user_home}/.ssh"
        touch "${user_home}/.ssh/authorized_keys"
        chmod 0700 "${user_home}/.ssh"
        chmod 0600 "${user_home}/.ssh/authorized_keys"
        chown -R "${u}:$(id -gn "${u}")" "${user_home}/.ssh"
        log_success "Configured secure permissions (0700/0600) on ${user_home}/.ssh for user '${u}'"
      else
        log_info "[DRY-RUN] Would configure ${user_home}/.ssh with 0700 and authorized_keys with 0600"
      fi
    fi
  done

  log_success "SSH server provisioning completed."
}

# ------------------------------------------------------------------------------
# Main
# ------------------------------------------------------------------------------
main() {
  parse_arguments "$@"

  if [[ "${GEN_INSTRUCTIONS}" -eq 1 ]]; then
    show_key_instructions
    exit 0
  fi

  if [[ "${CHECK_ONLY}" -eq 1 ]]; then
    check_ssh_status
    exit $?
  fi

  if [[ "${DRY_RUN}" -eq 0 ]]; then
    require_root "$@"
  fi

  provision_ssh
  check_ssh_status
}

main "$@"
