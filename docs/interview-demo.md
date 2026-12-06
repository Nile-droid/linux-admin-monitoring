# Live Interview Demonstration Script (5–10 Minutes)

This script gives you an exact, professional, step-by-step walkthrough to demonstrate this project live to hiring managers, senior systems administrators, and DevOps engineers.

---

## Demo Overview & Time Allocation

```
+-----------------------------------------------------------------------------+
| 0:00 - 1:00 | 1. Introduction & Architecture Overview                       |
| 1:00 - 2:30 | 2. Server Provisioning & Idempotent Execution                 |
| 2:30 - 3:30 | 3. User, Group & SGID Permission Demonstration                |
| 3:30 - 5:00 | 4. OpenSSH Security & Hardened Configuration                  |
| 5:00 - 6:30 | 5. System Health Telemetry & Automated Backups                |
| 6:30 - 8:30 | 6. Dockerized Observability Stack (Prometheus + Grafana)      |
| 8:30 - 10:00| 7. Automated Test Suite & GitHub Actions CI/CD Pipeline       |
+-----------------------------------------------------------------------------+
```

---

## Step-by-Step Live Demonstration Walkthrough

### Step 1: Introduction & Architecture (1 Minute)
**What to say:**
> *"I built this automated Linux server provisioning and infrastructure monitoring platform to solve the operational challenge of manual server setup, unstandardized user permissions, and lack of real-time telemetry. The platform combines declarative Bash automation, hardened SSH administration, and a containerized Prometheus/Grafana observability stack validated through a multi-stage GitHub Actions CI/CD pipeline."*

**What to show:**
- Open `docs/architecture.md` and show the Mermaid architecture diagram.

---

### Step 2: Server Provisioning & Idempotency (1.5 Minutes)
**What to do in terminal:**
```bash
# 1. Run dry-run simulation first
./scripts/provision.sh --dry-run

# 2. Run actual provisioning
sudo ./scripts/provision.sh
```

**What to explain:**
- Highlight that the script is **fully idempotent**: it checks if groups and users exist (`getent group`, `id -u`) before attempting creation, meaning it can be run safely multiple times without errors.
- Point out the structured timestamped logging written to `logs/system.log`.

---

### Step 3: Users, Groups & SGID Permission Demo (1 Minute)
**What to do in terminal:**
```bash
# Verify user and group membership
id linuxadmin

# Inspect the shared directory and SGID permission bit
ls -ld /opt/linux-admin-monitoring/shared
```

**What to explain:**
- *"Notice the `2775` permission mode on `/opt/linux-admin-monitoring/shared`. The `s` bit indicates Set-GID (SGID). Any file created inside this directory by any user automatically inherits the `sysadmins` group, enabling team collaboration without permission conflicts."*

---

### Step 4: OpenSSH Server Hardening (1.5 Minutes)
**What to do in terminal:**
```bash
# Check SSH daemon status and ports
./scripts/ssh-setup.sh --check

# Show key generation instructions
./scripts/ssh-setup.sh --key-instructions
```

**What to explain:**
- *"We hardened OpenSSH using `/etc/ssh/sshd_config.d/99-security-hardening.conf` with modern ED25519 elliptic curve keys, disabled direct root login (`PermitRootLogin no`), restricted brute force attempts (`MaxAuthTries 3`), and strictly enforce `0700` and `0600` permissions on `.ssh` and `authorized_keys`."*

---

### Step 5: Health Diagnostics & Backup Automation (1.5 Minutes)
**What to do in terminal:**
```bash
# Run human-readable diagnostic report
./scripts/health-check.sh

# Run automated backup
./scripts/backup.sh
```

**What to explain:**
- *"Our diagnostic script captures CPU load, RAM, swap, and disk percentages with non-zero exit codes on threshold breaches, supporting automated monitoring integrations via `--json`."*
- *"The backup tool packages configuration files into timestamped tarballs, generates SHA-256 integrity checksums, automatically prunes archives older than 5 generations, and strictly excludes private SSH keys from ever being archived."*

---

### Step 6: Docker Observability Stack (2 Minutes)
**What to do in terminal & browser:**
```bash
# Show container status
cd monitoring && docker compose ps
```
- Open **Grafana** at `http://localhost:3000` (Login: `admin` / `admin`).
- Open **Prometheus** at `http://localhost:9090/targets` and `http://localhost:9090/rules`.

**What to explain:**
- In Grafana: Show the pre-provisioned **Linux Server Administration & Infrastructure Metrics** dashboard (CPU breakdown, Load averages, RAM distribution, Root Disk gauge, and Network throughput).
- In Prometheus: Show the 3 active scrape targets (`prometheus`, `node-exporter`, `alertmanager`) with `health: UP` and show the 6 alert rules (`HighCPUUsage`, `HighDiskUsage`, etc.).

---

### Step 7: Automated Tests & GitHub Actions CI (1.5 Minutes)
**What to do in terminal & GitHub:**
```bash
# Execute local test suite
./tests/run_tests.sh
```
- Open GitHub repository -> **Actions** tab.

**What to explain:**
- *"Every commit triggers a multi-stage GitHub Actions pipeline that runs ShellCheck linting, `bash -n` syntax validation, `promtool` alert rule checking, and automated permission tests in an isolated runner before permitting merges."*
