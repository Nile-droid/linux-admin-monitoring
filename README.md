# Automated Linux Server Provisioning, Monitoring & CI/CD Platform

An enterprise-ready, fully automated Linux administration, system provisioning, and infrastructure observability platform designed for **WSL2 Ubuntu 24.04 LTS** and native Linux server environments.

[![CI/CD Pipeline](https://github.com/Nile-droid/linux-admin-monitoring/actions/workflows/ci.yml/badge.svg)](https://github.com/Nile-droid/linux-admin-monitoring/actions)
[![Live Demo](https://img.shields.io/badge/Live%20Web%20Console-Vercel-000000.svg?logo=vercel)](https://linux-admin-monitoring.vercel.app)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![ShellCheck](https://img.shields.io/badge/ShellCheck-Passing-brightgreen.svg)](https://www.shellcheck.net/)
[![Docker](https://img.shields.io/badge/Docker-Compose%20v2-blue.svg)](https://docs.docker.com/compose/)
[![Prometheus](https://img.shields.io/badge/Prometheus-v2.51.0-orange.svg)](https://prometheus.io/)
[![Grafana](https://img.shields.io/badge/Grafana-v10.4.0-red.svg)](https://grafana.com/)

---

## 📖 Table of Contents
1. [Overview](#overview)
2. [Why I Built This Project](#why-i-built-this-project)
3. [Problem Statement](#problem-statement)
4. [Objectives](#objectives)
5. [Architecture](#architecture)
6. [Features](#features)
7. [Technology Stack](#technology-stack)
8. [Project Structure](#project-structure)
9. [Prerequisites](#prerequisites)
10. [Installation & Setup](#installation--setup)
11. [Operational Runbook](#operational-runbook)
    - [Server Provisioning](#how-to-run-provisioning)
    - [System Health Checks](#how-to-run-health-check)
    - [Automated Backups](#how-to-run-backup)
    - [Monitoring Stack (Docker)](#how-to-start-monitoring)
    - [SSH Hardening & Keys](#ssh-setup--key-authentication)
12. [Accessing Web Consoles](#accessing-web-consoles)
13. [Automated Testing Suite](#automated-testing-suite)
14. [CI/CD Pipeline](#cicd-pipeline)
15. [Git Workflow](#git-setup--version-control-commands)
16. [Troubleshooting Playbook](#troubleshooting)
17. [Security Considerations](#security-considerations)
18. [WSL2 Environment Limitations](#limitations-in-wsl2)
19. [Future Improvements](#future-improvements)
20. [Interview Demonstration Script](#how-i-demonstrate-this-project-in-an-interview)

---

## Overview

This project automates the end-to-end lifecycle of a Linux system administrator: from declarative server provisioning, user/group management, and SSH security hardening to real-time resource telemetry collection, automated checksummed backups, containerized observability with **Prometheus** + **Node Exporter** + **Grafana**, and multi-stage **GitHub Actions** CI/CD validation.

---

## Why I Built This Project

Manual server configuration is prone to human error, configuration drift, security oversights (such as weak SSH ciphers or root logins), and lack of visibility into resource bottlenecks. I built this platform to:
1. Provide a **reproducible, declarative, and idempotent** provisioning foundation for Ubuntu Linux servers.
2. Establish real-time **metric collection and automated alerting** on CPU, RAM, storage, and network performance.
3. Apply modern DevOps practices (**ShellCheck static analysis, automated Bats/Bash test suites, and GitHub Actions CI pipelines**) to systems administration.

---

## Problem Statement

When deploying infrastructure:
- **Configuration Drift**: Repeated manual adjustments lead to undocumented server states.
- **Security Vulnerabilities**: Default SSH configurations often allow password brute-forcing, weak permissions on `.ssh`, and direct root logins.
- **Blind Spots**: Administrators lack real-time visibility into CPU spikes, memory leaks, and disk exhaustion before service degradation occurs.
- **Untested Automation**: Infrastructure scripts often lack unit tests and static analysis.

---

## Objectives

- **Automate Provisioning**: Build idempotent Bash scripts with `--dry-run`, `--check`, and structured timestamped logging.
- **Implement RBAC & Permissions**: Enforce user/group access control and collaborative directory structures using **SGID (`2775`)**.
- **Harden OpenSSH**: Restrict root access, limit authentication attempts, and implement **ED25519** key-based authentication.
- **Deploy Containerized Monitoring**: Run Prometheus, Node Exporter, Grafana, and Alertmanager using Docker Compose.
- **Automate Quality & CI/CD**: Build multi-stage GitHub Actions workflows executing ShellCheck, YAML validation, Prometheus `promtool` checks, and automated assertion tests.

---

## Architecture

```mermaid
flowchart TD
    subgraph Host["Host Environment (Windows 11 + WSL2 / Linux Server)"]
        subgraph LinuxHost["Ubuntu 24.04 LTS (Guest Kernel)"]
            Admin["Administrator / DevOps"] -->|CLI| Scripts["Bash Automation Suite\n(scripts/)"]
            
            Scripts --> Prov["provision.sh\n(Idempotent RBAC & Directories)"]
            Scripts --> SSHConf["ssh-setup.sh\n(ED25519 & Hardened sshd)"]
            Scripts --> Diag["health-check.sh\n(System Telemetry & Alerts)"]
            Scripts --> BKP["backup.sh\n(Tarball & SHA256 Checksums)"]
            
            subgraph DockerEnv["Docker Compose Orchestration"]
                subgraph BridgeNet["Isolated Bridge Network: linux_admin_monitoring_network"]
                    NodeExp["Node Exporter (:9100)\n/proc, /sys, /rootfs"]
                    Prom["Prometheus TSDB (:9090)\nScrape 15s | Evaluate Rules"]
                    AlertMgr["Alertmanager (:9093)\nRoute & Dispatch Alerts"]
                    Graf["Grafana (:3000)\nAuto-Provisioned Dashboards"]
                    
                    NodeExp -->|/metrics| Prom
                    Prom -->|/api/v2/alerts| AlertMgr
                    Prom -->|PromQL Engine| Graf
                end
            end
        end
        
        Browser["Web Browser Client"] -->|HTTP :3000| Graf
        Browser -->|HTTP :9090| Prom
    end

    subgraph CI["GitHub Cloud Infrastructure"]
        Git["git push origin main"] --> GHA["GitHub Actions Workflow (.github/workflows/ci.yml)"]
        GHA --> Linter["ShellCheck & yamllint"]
        GHA --> PromCheck["promtool check rules & config"]
        GHA --> Tests["Automated Test Suites (tests/run_tests.sh)"]
        GHA --> DCTest["Docker Compose Validation"]
    end
```

---

## Features

- ✅ **Idempotent Server Provisioning**: Safely executes multiple times without duplicating accounts or corrupting state.
- ✅ **SGID Team Collaboration**: Shared folders (`/opt/linux-admin-monitoring/shared`) with `chmod 2775` guarantee group ownership inheritance.
- ✅ **Hardened OpenSSH Security**: Enforces `PermitRootLogin no`, `MaxAuthTries 3`, `PubkeyAuthentication yes`, and `0700`/`0600` permissions.
- ✅ **System Health Diagnostics**: Collects CPU load, RAM, swap, disk partition usage, open TCP ports, and container health, returning non-zero exit codes on threshold violations.
- ✅ **Automated Checksummed Backups**: Packages configurations into timestamped tarballs, computes SHA-256 digests, prunes backups beyond 5 generations, and protects private keys.
- ✅ **Containerized Observability**: Pre-configured Prometheus scraping Node Exporter every 15s with 6 alert rules.
- ✅ **Auto-Provisioned Grafana Dashboard**: Immediate visualization for CPU breakdown, load averages, memory distribution, disk space, and network bandwidth.
- ✅ **Automated Test Suite**: 29 automated test assertions across 4 test suites with 100% pass rate.
- ✅ **Quality Gated CI/CD**: GitHub Actions workflow running ShellCheck, `bash -n`, `promtool`, and integration tests on every commit.

---

## Technology Stack

| Domain | Technology | Version | Purpose |
| :--- | :--- | :--- | :--- |
| **Operating System** | Ubuntu Linux (WSL2 / Server) | 24.04 LTS | Base execution environment & kernel |
| **Shell Scripting** | GNU Bash | 5.2+ | System automation, provisioning, diagnostics |
| **Static Analysis** | ShellCheck | Stable | Shell script linting and security checks |
| **Containers** | Docker Engine & Docker Compose | v2.x | Multi-container service orchestration |
| **Metrics Exporter**| Prometheus Node Exporter | v1.7.0 | Host Linux kernel & OS telemetry exporter |
| **Time-Series DB** | Prometheus | v2.51.0 | Metric ingestion, TSDB, PromQL, alert evaluation |
| **Alerting** | Prometheus Alertmanager | v0.27.0 | Alert routing and notification dispatch |
| **Visualization** | Grafana OSS | v10.4.0 | Interactive dashboards & metric analytics |
| **CI/CD** | GitHub Actions | v4 | Automated linting, test execution, and validation |
| **Build Tool** | GNU Make | 4.3+ | CLI developer and operational shortcuts |

---

## Project Structure

```text
linux-admin-monitoring/
├── .editorconfig                   # Line ending & indentation standards
├── .gitignore                      # Security rules ignoring private keys, secrets, logs
├── LICENSE                         # MIT Open-Source License
├── Makefile                        # CLI shortcuts for provisioning, testing, monitoring
├── README.md                       # Master project documentation
├── .github/
│   └── workflows/
│       └── ci.yml                  # Multi-stage CI pipeline (ShellCheck, promtool, tests)
├── config/
│   ├── users.conf                  # Declarative user & group definitions
│   └── directories.conf            # Declarative managed directories & permission modes
├── docs/
│   ├── architecture.md             # System architecture & data flow diagrams
│   ├── installation.md             # Complete installation from scratch
│   ├── linux-admin-guide.md        # Core Linux administration handbook
│   ├── ssh-guide.md                # SSH administration & ED25519 cryptography
│   ├── monitoring-guide.md         # Prometheus, Node Exporter, PromQL & Grafana guide
│   ├── docker-guide.md             # Containerization, networking, and volumes
│   ├── ci-cd-guide.md              # GitHub Actions CI/CD workflows
│   ├── troubleshooting.md          # Real-world operational troubleshooting playbooks
│   ├── interview-demo.md           # 5–10 minute live interview demonstration script
│   ├── commands-cheatsheet.md      # Command reference with examples & expected outputs
│   └── interview-questions.md      # 30 technical interview questions & detailed answers
├── logs/
│   └── .gitkeep                    # Directory anchor for runtime logs
├── monitoring/
│   ├── docker-compose.yml          # Compose file for Prometheus, Node Exporter, Grafana, Alertmgr
│   ├── alertmanager/
│   │   └── alertmanager.yml        # Alert routing & receiver definitions
│   ├── prometheus/
│   │   ├── prometheus.yml          # Scrape configuration & targets
│   │   └── rules/
│   │       └── alerts.yml          # Metric alerting rules (CPU, RAM, Disk, Network, Host)
│   └── grafana/
│       └── provisioning/
│           ├── datasources/
│           │   └── prometheus.yml  # Auto-provisioned Prometheus datasource
│           └── dashboards/
│               ├── dashboards.yml  # Auto-provisioned dashboard provider
│               └── json/
│                   └── system_dashboard.json # Curated Linux system monitoring dashboard
├── scripts/
│   ├── common.sh                   # Shared utility library (logging, colors, traps, asserts)
│   ├── provision.sh                # Main server provisioning orchestrator
│   ├── ssh-setup.sh                # OpenSSH installation & security hardening
│   ├── health-check.sh             # System telemetry diagnostic & threshold checker
│   └── backup.sh                   # Automated archive packaging & checksum verification
└── tests/
    ├── test_provision.sh           # Provisioning syntax & config test suite
    ├── test_health_check.sh        # Health check & JSON schema test suite
    ├── test_permissions.sh         # SGID bit inheritance & SSH permission test suite
    └── run_tests.sh                # Master automated test suite runner
```

---

## Prerequisites

- **Windows 11** with **WSL2 (Ubuntu 24.04 LTS)** or a native **Ubuntu Linux** server.
- **Docker Desktop** (with WSL2 integration enabled) or Docker Engine on Linux.
- **Git** and **Make**.

---

## Installation & Setup

```bash
# 1. Clone the repository
git clone https://github.com/Nile-droid/linux-admin-monitoring.git
cd linux-admin-monitoring

# 2. Grant executable permissions
chmod +x scripts/*.sh tests/*.sh

# 3. View available Make targets
make help
```

---

## Operational Runbook

### How to Run Provisioning
```bash
# Dry-run simulation (no root required, verifies actions safely):
make provision-dry-run
# Or: ./scripts/provision.sh --dry-run

# Execute full provisioning (requires sudo):
make provision
# Or: sudo ./scripts/provision.sh
```

### How to Run Health Check
```bash
# Human-readable diagnostic report:
make health-check
# Or: ./scripts/health-check.sh

# Structured JSON export:
make health-check-json
# Or: ./scripts/health-check.sh --json
```

### How to Run Backup
```bash
# Generate timestamped backup archive with SHA256 checksum:
make backup
# Or: ./scripts/backup.sh
```

### How to Start Monitoring
```bash
# Start Prometheus, Node Exporter, Grafana & Alertmanager:
make docker-up
# Or: cd monitoring && docker compose up -d

# Verify running container health:
make docker-status
# Or: cd monitoring && docker compose ps
```

### SSH Setup & Key Authentication
```bash
# View ED25519 key generation guide:
make ssh-keys

# Provision and harden OpenSSH Server (requires sudo):
make ssh-setup

# Inspect SSH daemon status and port 22 binding:
make ssh-check
```

---

## Accessing Web Consoles

| Service | Local URL | Default Credentials | Description |
| :--- | :--- | :--- | :--- |
| **Grafana** | [http://localhost:3000](http://localhost:3000) | `admin` / `admin` | Real-time dashboards for CPU, Memory, Disk, Network |
| **Prometheus** | [http://localhost:9090](http://localhost:9090) | *None* | Metric browser, Targets (`/targets`), Alert Rules (`/rules`) |
| **Node Exporter** | [http://localhost:9100/metrics](http://localhost:9100/metrics) | *None* | Raw host kernel metrics endpoint |
| **Alertmanager** | [http://localhost:9093](http://localhost:9093) | *None* | Alert routing, silencing, and notification status |

---

## Automated Testing Suite

The repository includes an automated testing framework verifying syntax, RBAC configs, SGID inheritance, SSH directory permissions, and Docker configurations.

```bash
# Run all automated test suites
make test
# Or: ./tests/run_tests.sh
```

**Test Coverage Summary:**
- `test_provision.sh`: Syntax checks (`bash -n`), configuration existence, user parsing, CLI flags (`--help`, `--dry-run`).
- `test_health_check.sh`: Syntax checks, `--json` format validation, threshold flags.
- `test_permissions.sh`: Executable bit verification, SGID `2775` bit persistence, file group inheritance, SSH `0700`/`0600` permission rules, private key backup exclusion.
- `Docker checks`: `docker compose config` syntax validation.

---

## CI/CD Pipeline

The `.github/workflows/ci.yml` pipeline automatically validates every push and pull request across 3 jobs:
1. **`lint-and-validate`**: Runs **ShellCheck** across all scripts, validates **`bash -n`** syntax, runs **`yamllint`**, and checks Prometheus alert rules using **`promtool`**.
2. **`test-suite`**: Executes the test runner (`tests/run_tests.sh`), tests dry-run provisioning, verifies JSON health metrics, and validates backup checksums.
3. **`docker-validation`**: Validates `docker-compose.yml`, launches containers in an Ubuntu runner, and probes HTTP endpoints (`:9090`, `:9100`, `:3000`, `:9093`).

---

## Git Setup & Version Control Commands

```bash
# Initialize git repository
git init

# Link your GitHub remote repository
git remote add origin https://github.com/Nile-droid/linux-admin-monitoring.git

# Stage all files (protected by .gitignore)
git add .

# Create initial commit
git commit -m "feat: initial release of Linux server provisioning and monitoring platform"

# Set default branch and push to GitHub
git branch -M main
git push -u origin main
```

---

## Troubleshooting

See [`docs/troubleshooting.md`](docs/troubleshooting.md) for detailed diagnostics.

- **CRLF Line Endings**: If scripts fail with `\r` errors when cloned on Windows, run `sed -i 's/\r$//' scripts/*.sh tests/*.sh`.
- **Permission Denied**: Ensure scripts are executable (`chmod +x scripts/*.sh`).
- **SSH Connection Refused**: Start daemon with `sudo service ssh restart` and verify port 22 with `ss -tuln`.
- **Prometheus Target Down**: Check Docker logs with `docker compose logs prometheus` and test container DNS resolution.

---

## Security Considerations

1. **No Secrets in Git**: `.gitignore` strictly blocks all private SSH keys (`id_rsa`, `id_ed25519`), `.env` files, certificates, and credentials.
2. **Least Privilege**: Users are given only required supplementary groups; sudoers rules avoid wildcard permissions.
3. **Read-Only Telemetry**: Node Exporter and Prometheus mount host filesystems (`/proc`, `/sys`, `/etc/prometheus`) in read-only mode (`:ro`).
4. **Local Isolation**: SSH and monitoring ports are bound locally without exposing ports to the public WAN.

---

## Limitations in WSL2

- **Systemd vs SysV Init**: In some older WSL2 instances without systemd enabled, services are managed via `service ssh status` rather than `systemctl`.
- **Virtual Network**: WSL2 operates behind a virtualized internal NAT. SSH connections from the host Windows machine connect to `localhost:22`.

---

## Future Improvements

- **Ansible & Terraform Integration**: Port Bash provisioning scripts into modular Ansible playbooks and Terraform modules for cloud infrastructure.
- **Centralized Log Aggregation**: Integrate Promtail and Grafana Loki for log indexing and querying.
- **Alert Dispatching**: Configure Alertmanager receivers for Slack, Discord, or PagerDuty webhooks.

---

## How I Demonstrate This Project in an Interview

Follow the 5–10 minute demonstration sequence detailed in [`docs/interview-demo.md`](docs/interview-demo.md):
1. **Explain the Architecture** (Show Mermaid diagram in `docs/architecture.md`).
2. **Run System Health Diagnostics** (`./scripts/health-check.sh`).
3. **Execute Idempotent Server Provisioning** (`sudo ./scripts/provision.sh`).
4. **Demonstrate User, Group & SGID Permissions** (`id linuxadmin`, `ls -ld /opt/linux-admin-monitoring/shared`).
5. **Showcase SSH Security & Hardening** (`./scripts/ssh-setup.sh --check`).
6. **Display Live Metrics in Grafana & Prometheus** (Open `http://localhost:3000` and `http://localhost:9090/targets`).
7. **Show Automated Tests & CI/CD Pipeline** (Run `./tests/run_tests.sh` and show green GitHub Actions CI run).

---

## 📄 License
This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
