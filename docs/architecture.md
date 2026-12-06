# System Architecture & Technical Design

## 1. Overview

The **Automated Linux Server Provisioning, Monitoring & CI/CD Platform** is an enterprise-grade Linux administration and infrastructure observability platform. It is engineered to operate seamlessly across **WSL2 Ubuntu 24.04 LTS** and native bare-metal / cloud Linux servers (e.g., AWS EC2, Ubuntu Server).

```mermaid
flowchart TD
    subgraph Host["Host Environment (Windows 11 / Linux)"]
        subgraph WSL["Ubuntu 24.04 LTS (WSL2 / Server)"]
            Admin["Administrator / CI Pipeline"] -->|Executes| Prov["Bash Provisioning Suite\n(scripts/provision.sh)"]
            Prov --> Users["Users & Groups\n(linuxadmin, sysadmins)"]
            Prov --> Perms["Permissions & SGID\n(/opt/.../shared: 2775)"]
            Prov --> SSH["OpenSSH Hardening\n(scripts/ssh-setup.sh)"]
            Prov --> Diag["Diagnostics & Backups\n(health-check.sh, backup.sh)"]
            
            subgraph DockerEngine["Docker Daemon (docker compose)"]
                subgraph MonNet["Bridge Network: linux_admin_monitoring_network"]
                    NodeExp["Node Exporter\n(Port 9100)\n/proc, /sys, /rootfs"]
                    Prom["Prometheus TSDB\n(Port 9090)\nScrapes 15s, Evaluates Rules"]
                    AlertMgr["Alertmanager\n(Port 9093)\nRoute & Dispatch Alerts"]
                    Graf["Grafana\n(Port 3000)\nAuto-Provisioned Dashboards"]
                    
                    NodeExp -->|Metrics /metrics| Prom
                    Prom -->|Alerts /api/v2/alerts| AlertMgr
                    Prom -->|PromQL Proxy| Graf
                end
            end
        end
        
        Browser["User Web Browser\n(http://localhost:3000)"] --> Graf
        PromWeb["Prometheus UI\n(http://localhost:9090)"] --> Prom
    end
    
    subgraph CloudCI["GitHub Cloud Platform"]
        GitPush["git push origin main"] --> GHA["GitHub Actions CI Pipeline\n(.github/workflows/ci.yml)"]
        GHA --> SC["ShellCheck Linter"]
        GHA --> PT["Promtool Rule Check"]
        GHA --> Bats["Automated Test Suites\n(tests/run_tests.sh)"]
        GHA --> DCConfig["Docker Compose Config"]
    end
```

---

## 2. Core Subsystems

### A. Automation & Provisioning Engine (`scripts/`)
- **Idempotent Provisioning (`provision.sh`)**: Declaratively provisions users, groups, and directory permission trees from configuration files (`config/users.conf`, `config/directories.conf`).
- **Shared Function Library (`common.sh`)**: Centralizes structured logging (ISO timestamp, level, message), ANSI formatting, privilege enforcement (`EUID == 0`), error trapping (`set -euo pipefail`), and environment detection (WSL2 vs Native).
- **SSH Hardening Engine (`ssh-setup.sh`)**: Automates OpenSSH daemon configuration, disables insecure protocols, enforces key-based authentication with ED25519, and verifies `.ssh` directory permissions (0700) and `authorized_keys` (0600).
- **Health Diagnostics (`health-check.sh`)**: Telemetry collector that audits CPU load, RAM usage, swap, root partition consumption, open ports, SSH, and Docker daemon states against configurable thresholds.
- **Backup Automation (`backup.sh`)**: Creates timestamped tarball archives with secret exclusions (`id_rsa`, `id_ed25519`, `*.pem`, `*.key`), computes SHA-256 checksums, and manages a 5-generation retention policy.

### B. Observability & Telemetry Infrastructure (`monitoring/`)
- **Node Exporter (`:9100`)**: Gathers kernel-level host metrics by mounting `/proc`, `/sys`, and `/` in read-only mode inside the container.
- **Prometheus TSDB (`:9090`)**: Scrapes telemetry endpoints every 15 seconds, stores time-series data with a 15-day retention policy, and periodically evaluates alerting rules.
- **Alertmanager (`:9093`)**: Manages alert deduplication, grouping, inhibition, and routing.
- **Grafana (`:3000`)**: Data visualization platform pre-configured with automated datasource definitions and a tailored **Linux Server Administration & Infrastructure Metrics** dashboard.

### C. Continuous Integration & Quality Gate (`.github/workflows/ci.yml`)
- **Static Analysis**: ShellCheck verifies all shell scripts against POSIX and Bash standards.
- **Syntax Validation**: `bash -n` checks for parse errors.
- **Config & Rule Verification**: `promtool check config` and `promtool check rules` validate Prometheus configurations.
- **Automated Testing Suite**: Executes `tests/run_tests.sh` to validate permissions, SGID bit inheritance, and CLI flags.

---

## 3. Data Flow & Security Model

1. **Host Isolation**: The Docker monitoring stack runs in an isolated user-defined bridge network (`linux_admin_monitoring_network`).
2. **Read-Only Volume Mounts**: Host telemetry mounts (`/proc`, `/sys`, `/rootfs`) and configuration files are mounted as read-only (`:ro`) to prevent containers from modifying the host system.
3. **Secret Protection**: `.gitignore` strictly prohibits committing SSH private keys, `.env` files, certificates, or unencrypted secrets.
4. **Principle of Least Privilege**: Users are granted only the supplementary group memberships required for their operational roles.
