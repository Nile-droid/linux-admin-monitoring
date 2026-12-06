# Installation & Quickstart Guide

This guide provides end-to-end instructions for installing and running the project from scratch on **Windows 11 with WSL2 Ubuntu 24.04 LTS** or a native Ubuntu Linux machine.

---

## 1. Prerequisites

### Windows 11 / WSL2 Host:
- **WSL2** installed with **Ubuntu 24.04 LTS**:
  ```powershell
  wsl --install -d Ubuntu-24.04
  ```
- **Docker Desktop** installed with WSL2 Integration enabled (Settings -> Resources -> WSL Integration -> Enable for Ubuntu-24.04).
- **Git** for version control.

### Native Linux / EC2 Host:
- Ubuntu 22.04 LTS or 24.04 LTS.
- Docker & Docker Compose Plugin:
  ```bash
  sudo apt-get update
  sudo apt-get install -y docker.io docker-compose-v2 git make
  sudo usermod -aG docker "$USER"
  newgrp docker
  ```

---

## 2. Clone and Navigate to Repository

Open your Ubuntu WSL2 terminal or Linux shell:

```bash
# Clone the repository
git clone https://github.com/Nile-droid/linux-admin-monitoring.git

# Enter the project directory
cd linux-admin-monitoring

# Set executable permissions on scripts and test suites
chmod +x scripts/*.sh tests/*.sh
```

---

## 3. Step-by-Step Execution Guide

### Step 1: Run Provisioning in Dry-Run Mode (Safe Simulation)
Simulate the provisioning process to verify what changes would be made without modifying the system:
```bash
./scripts/provision.sh --dry-run
```

### Step 2: Execute System Provisioning
Execute the full idempotent provisioning with administrative privileges:
```bash
sudo ./scripts/provision.sh
```
*What this does:*
- Creates `sysadmins`, `developers`, and `auditors` groups.
- Creates `linuxadmin`, `devuser`, and `audituser` system accounts.
- Creates `/opt/linux-admin-monitoring/shared` with SGID mode `2775`.
- Creates `/var/log/sysadmin` and `/opt/linux-admin-monitoring/backups`.
- Validates the resulting system state.

### Step 3: Configure and Verify OpenSSH Server
Set up and harden the SSH service:
```bash
# View ED25519 key generation instructions
./scripts/ssh-setup.sh --key-instructions

# Provision and harden SSH daemon (requires sudo)
sudo ./scripts/ssh-setup.sh

# Inspect SSH daemon status
./scripts/ssh-setup.sh --check
```

### Step 4: Run System Health Diagnostics
Check CPU, memory, disk, network, and service telemetry:
```bash
# Standard formatted diagnostic report
./scripts/health-check.sh

# JSON format output for automated monitoring pipelines
./scripts/health-check.sh --json
```

### Step 5: Run Configuration Backup
Create a verified, timestamped backup archive:
```bash
./scripts/backup.sh
```

### Step 6: Launch Docker Monitoring Infrastructure
Start the Prometheus, Node Exporter, Grafana, and Alertmanager stack:
```bash
# Using Makefile shortcut:
make docker-up

# Or directly using Docker Compose:
cd monitoring && docker compose up -d
```

Verify container health:
```bash
docker compose ps
```

---

## 4. Accessing Web User Interfaces

| Service | URL | Default Credentials | Description |
| :--- | :--- | :--- | :--- |
| **Grafana** | `http://localhost:3000` | `admin` / `admin` | Real-time dashboards for CPU, RAM, Disk, Network |
| **Prometheus** | `http://localhost:9090` | None | Metric browser, Targets (`/targets`), Alert Rules (`/rules`) |
| **Node Exporter** | `http://localhost:9100/metrics` | None | Raw kernel telemetry exporter |
| **Alertmanager** | `http://localhost:9093` | None | Alert routing, silences, and notification status |

---

## 5. Running Automated Tests & Quality Checks

```bash
# Run all automated test suites
./tests/run_tests.sh

# Or using Makefile
make test

# Run ShellCheck static analysis
make lint
```
