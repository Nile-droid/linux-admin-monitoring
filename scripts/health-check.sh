#!/usr/bin/env bash
# ==============================================================================
# Linux Administration & Monitoring Automation Project
# System Health Check & Resource Diagnostic Tool (scripts/health-check.sh)
# ==============================================================================
# Description:
#   Collects system telemetry (CPU, Memory, Disk, Network, Services, Docker),
#   evaluates threshold violations, and returns status codes for alerting.
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/common.sh
source "${SCRIPT_DIR}/common.sh"

trap 'trap_error $? $LINENO "$BASH_COMMAND"' ERR

# ------------------------------------------------------------------------------
# Configurable Thresholds & Defaults
# ------------------------------------------------------------------------------
DISK_THRESHOLD=80       # Percent disk usage warning threshold
MEMORY_THRESHOLD=80     # Percent memory usage warning threshold
CPU_LOAD_FACTOR=2.0     # Multiplier of CPU core count for load warning
OUTPUT_JSON=0
OVERALL_STATUS=0        # 0 = OK, 1 = Warning, 2 = Critical

# ------------------------------------------------------------------------------
# Usage & Help
# ------------------------------------------------------------------------------
show_help() {
  cat << 'EOF'
Usage: ./scripts/health-check.sh [OPTIONS]

System Resource Telemetry & Health Diagnostics

OPTIONS:
  -h, --help               Show this help message and exit
  -j, --json               Output diagnostics in structured JSON format
  --threshold-disk NUM     Set disk usage percentage threshold (default: 80)
  --threshold-mem NUM      Set memory usage percentage threshold (default: 80)

EXIT CODES:
  0 : All health checks PASSED and metrics are within normal thresholds
  1 : One or more metrics EXCEEDED warning thresholds
  2 : CRITICAL failure (essential service down or resource exhaustion)

EXAMPLES:
  # Standard health diagnostic:
  ./scripts/health-check.sh

  # JSON format for automated pipelines:
  ./scripts/health-check.sh --json
EOF
}

# ------------------------------------------------------------------------------
# Argument Parsing
# ------------------------------------------------------------------------------
parse_arguments() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -h|--help)
        show_help
        exit 0
        ;;
      -j|--json)
        OUTPUT_JSON=1
        shift
        ;;
      --threshold-disk)
        if [[ -n "${2:-}" && "$2" =~ ^[0-9]+$ ]]; then
          DISK_THRESHOLD="$2"
          shift 2
        else
          log_error "Invalid number for --threshold-disk"
          exit 1
        fi
        ;;
      --threshold-mem)
        if [[ -n "${2:-}" && "$2" =~ ^[0-9]+$ ]]; then
          MEMORY_THRESHOLD="$2"
          shift 2
        else
          log_error "Invalid number for --threshold-mem"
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
# Collect Diagnostics
# ------------------------------------------------------------------------------
run_diagnostics() {
  local hostname_val os_val kernel_val uptime_val
  local cpu_cores load_1m load_5m load_15m
  local mem_total mem_used mem_free mem_avail mem_pct
  local swap_total swap_used swap_free swap_pct
  local disk_total disk_used disk_avail disk_pct
  local primary_ip primary_iface
  local ssh_status docker_status
  local alerts=()

  # Basic Info
  hostname_val="$(get_hostname)"
  os_val="$(get_os_info)"
  kernel_val="$(uname -r)"
  uptime_val="$(uptime -p 2>/dev/null || uptime | awk -F'( |,|:)+' '{print $6,"hrs",$7,"min"}')"

  # CPU & Load Average
  cpu_cores="$(nproc 2>/dev/null || grep -c ^processor /proc/cpuinfo || echo 1)"
  read -r load_1m load_5m load_15m _ < /proc/loadavg
  
  # Memory Metrics (in MB)
  if command_exists free; then
    mem_total="$(free -m | awk '/Mem:/ {print $2}')"
    mem_used="$(free -m | awk '/Mem:/ {print $3}')"
    mem_free="$(free -m | awk '/Mem:/ {print $4}')"
    mem_avail="$(free -m | awk '/Mem:/ {print $7}')"
    if [[ "${mem_total}" -gt 0 ]]; then
      mem_pct=$(( (mem_used * 100) / mem_total ))
    else
      mem_pct=0
    fi

    swap_total="$(free -m | awk '/Swap:/ {print $2}')"
    swap_used="$(free -m | awk '/Swap:/ {print $3}')"
    swap_free="$(free -m | awk '/Swap:/ {print $4}')"
    if [[ "${swap_total}" -gt 0 ]]; then
      swap_pct=$(( (swap_used * 100) / swap_total ))
    else
      swap_pct=0
    fi
  else
    mem_total=0; mem_used=0; mem_free=0; mem_avail=0; mem_pct=0
    swap_total=0; swap_used=0; swap_free=0; swap_pct=0
  fi

  # Disk Metrics
  disk_total="$(df -h / | awk 'NR==2 {print $2}')"
  disk_used="$(df -h / | awk 'NR==2 {print $3}')"
  disk_avail="$(df -h / | awk 'NR==2 {print $4}')"
  disk_pct="$(df / | awk 'NR==2 {print $5}' | tr -d '%')"

  # Network
  primary_iface="$(get_primary_interface)"
  primary_ip="$(get_primary_ip)"

  # Service Status
  ssh_status="INACTIVE"
  if command_exists systemctl && systemctl is-system-running >/dev/null 2>&1; then
    if systemctl is-active --quiet ssh || systemctl is-active --quiet sshd; then
      ssh_status="ACTIVE"
    fi
  elif command_exists service && service ssh status >/dev/null 2>&1; then
    ssh_status="ACTIVE"
  fi

  docker_status="INACTIVE"
  if command_exists docker && docker info >/dev/null 2>&1; then
    docker_status="RUNNING"
  fi

  # Threshold Evaluations
  if [[ "${disk_pct}" -ge "${DISK_THRESHOLD}" ]]; then
    alerts+=("DISK USAGE WARNING: Root partition is at ${disk_pct}% (Threshold: ${DISK_THRESHOLD}%)")
    OVERALL_STATUS=1
  fi

  if [[ "${mem_pct}" -ge "${MEMORY_THRESHOLD}" ]]; then
    alerts+=("MEMORY USAGE WARNING: Memory is at ${mem_pct}% (Threshold: ${MEMORY_THRESHOLD}%)")
    OVERALL_STATUS=1
  fi

  # Check high CPU load average against core count
  local max_load
  max_load="$(awk -v cores="${cpu_cores}" -v factor="${CPU_LOAD_FACTOR}" 'BEGIN {printf "%.2f", cores * factor}')"
  if (( $(echo "${load_1m} > ${max_load}" | bc -l 2>/dev/null || echo 0) )); then
    alerts+=("CPU LOAD WARNING: 1-minute load (${load_1m}) exceeds ${CPU_LOAD_FACTOR}x core threshold (${max_load})")
    OVERALL_STATUS=1
  fi

  # Output in JSON format if requested
  if [[ "${OUTPUT_JSON}" -eq 1 ]]; then
    cat << EOF
{
  "timestamp": "$(date -u +'%Y-%m-%dT%H:%M:%SZ')",
  "system": {
    "hostname": "${hostname_val}",
    "os": "${os_val}",
    "kernel": "${kernel_val}",
    "uptime": "${uptime_val}"
  },
  "cpu": {
    "cores": ${cpu_cores},
    "load_1m": ${load_1m},
    "load_5m": ${load_5m},
    "load_15m": ${load_15m}
  },
  "memory_mb": {
    "total": ${mem_total},
    "used": ${mem_used},
    "free": ${mem_free},
    "available": ${mem_avail},
    "percent_used": ${mem_pct}
  },
  "swap_mb": {
    "total": ${swap_total},
    "used": ${swap_used},
    "free": ${swap_free},
    "percent_used": ${swap_pct}
  },
  "disk": {
    "mount": "/",
    "total": "${disk_total}",
    "used": "${disk_used}",
    "available": "${disk_avail}",
    "percent_used": ${disk_pct}
  },
  "network": {
    "primary_interface": "${primary_iface}",
    "ip_address": "${primary_ip}"
  },
  "services": {
    "ssh": "${ssh_status}",
    "docker": "${docker_status}"
  },
  "status_code": ${OVERALL_STATUS}
}
EOF
    return 0
  fi

  # Standard Human-Readable Output
  log_header "Linux System Health Diagnostic Report"
  printf "Report Generated: %s\n\n" "$(date '+%Y-%m-%d %H:%M:%S %Z')"

  printf "%b[SYSTEM OVERVIEW]%b\n" "${COLOR_BOLD}" "${COLOR_RESET}"
  printf "  Hostname:       %-25s  OS:     %s\n" "${hostname_val}" "${os_val}"
  printf "  Kernel:         %-25s  Uptime: %s\n\n" "${kernel_val}" "${uptime_val}"

  printf "%b[CPU & LOAD]%b\n" "${COLOR_BOLD}" "${COLOR_RESET}"
  printf "  CPU Cores:      %-25s  Load Avg: %s (1m), %s (5m), %s (15m)\n\n" \
    "${cpu_cores}" "${load_1m}" "${load_5m}" "${load_15m}"

  printf "%b[MEMORY USAGE]%b\n" "${COLOR_BOLD}" "${COLOR_RESET}"
  printf "  RAM:            Total: %s MB | Used: %s MB (%s%%) | Free: %s MB | Avail: %s MB\n" \
    "${mem_total}" "${mem_used}" "${mem_pct}" "${mem_free}" "${mem_avail}"
  printf "  Swap:           Total: %s MB | Used: %s MB (%s%%) | Free: %s MB\n\n" \
    "${swap_total}" "${swap_used}" "${swap_pct}" "${swap_free}"

  printf "%b[STORAGE USAGE]%b\n" "${COLOR_BOLD}" "${COLOR_RESET}"
  printf "  Root (/):       Size: %s | Used: %s (%s%%) | Available: %s\n\n" \
    "${disk_total}" "${disk_used}" "${disk_pct}" "${disk_avail}"

  printf "%b[NETWORK TELEMETRY]%b\n" "${COLOR_BOLD}" "${COLOR_RESET}"
  printf "  Primary Interface: %-22s  IP Address: %s\n" "${primary_iface}" "${primary_ip}"
  if command_exists ss; then
    local listening_tcp
    listening_tcp="$(ss -tuln 2>/dev/null | grep -c LISTEN || echo 0)"
    printf "  Listening Ports:   %s TCP services active\n\n" "${listening_tcp}"
  else
    printf "\n"
  fi

  printf "%b[CORE SERVICES]%b\n" "${COLOR_BOLD}" "${COLOR_RESET}"
  if [[ "${ssh_status}" == "ACTIVE" ]]; then
    printf "  SSH Server:     %b[ACTIVE]%b\n" "${COLOR_GREEN}" "${COLOR_RESET}"
  else
    printf "  SSH Server:     %b[INACTIVE]%b\n" "${COLOR_YELLOW}" "${COLOR_RESET}"
  fi

  if [[ "${docker_status}" == "RUNNING" ]]; then
    printf "  Docker Daemon:  %b[RUNNING]%b\n" "${COLOR_GREEN}" "${COLOR_RESET}"
    
    # Check monitoring containers if docker is running
    local mon_containers
    mon_containers="$(docker ps --filter "name=prometheus|node-exporter|grafana|alertmanager" --format "{{.Names}}: {{.Status}}" 2>/dev/null || true)"
    if [[ -n "${mon_containers}" ]]; then
      printf "  Monitoring Containers:\n"
      while IFS= read -r c_line; do
        printf "    - %s\n" "${c_line}"
      done <<< "${mon_containers}"
    else
      printf "  Monitoring Containers: [None running]\n"
    fi
  else
    printf "  Docker Daemon:  %b[NOT RUNNING]%b\n" "${COLOR_YELLOW}" "${COLOR_RESET}"
  fi

  printf "\n%b[HEALTH SUMMARY]%b\n" "${COLOR_BOLD}" "${COLOR_RESET}"
  if [[ ${#alerts[@]} -eq 0 ]]; then
    log_success "System is HEALTHY (All resource metrics within threshold limits)."
  else
    for a in "${alerts[@]}"; do
      log_warn "  ! ${a}"
    done
  fi

  return ${OVERALL_STATUS}
}

# ------------------------------------------------------------------------------
# Main
# ------------------------------------------------------------------------------
main() {
  parse_arguments "$@"
  run_diagnostics
}

main "$@"
