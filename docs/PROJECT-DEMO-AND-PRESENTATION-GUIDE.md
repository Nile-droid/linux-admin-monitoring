# Master Project Execution & Live Demonstration Guide
### *Linux Server Provisioning, Observability & CI/CD Platform*

> **Target Audience**: Hiring Managers, Technical Interviewers, Project Evaluators, Clients, and College Professors.  
> **Estimated Demo Duration**: 5 to 10 Minutes.  
> **Key Goal**: Deliver an unforgettable, high-impact demonstration by clearly articulating **Why** this platform was built, **Why** each technology was selected, **How** it was engineered step-by-step from scratch, and **Where to click** in Grafana, Prometheus, and the Web Console during a live presentation.

---

## 📑 Table of Contents

### Part I: The Architectural Blueprint & Engineering Strategy
1. [Why This Project Was Created & Who It Is For](#1-why-this-project-was-created--who-it-is-for)
   - 1.1 [The Real-World Industry Problem Statement](#11-the-real-world-industry-problem-statement)
   - 1.2 [Who This Project Is Built For](#12-who-this-project-is-built-for)
   - 1.3 [Key Project Objectives & Business Value](#13-key-project-objectives--business-value)
2. [Technology Stack Decisions & Deep Justifications (The "Why")](#2-technology-stack-decisions--deep-justifications-the-why)
   - 2.1 [Complete Technology Comparison Matrix](#21-complete-technology-comparison-matrix)
   - 2.2 [Why GNU Bash 5.2+ (vs Python / Ansible)](#22-why-gnu-bash-52-vs-python--ansible)
   - 2.3 [Why Prometheus TSDB (vs ELK Stack / Datadog / CloudWatch)](#23-why-prometheus-tsdb-vs-elk-stack--datadog--cloudwatch)
   - 2.4 [Why Grafana OSS (vs Custom Web UI / Kibana)](#24-why-grafana-oss-vs-custom-web-ui--kibana)
   - 2.5 [Why Node Exporter (Kernel-Level `/proc` & `/sys` Telemetry)](#25-why-node-exporter-kernel-level-proc--sys-telemetry)
   - 2.6 [Why Docker Compose v2 (vs Kubernetes / Bare-Metal)](#26-why-docker-compose-v2-vs-kubernetes--bare-metal)
   - 2.7 [Why ED25519 Elliptic Curve Cryptography (vs Legacy RSA)](#27-why-ed25519-elliptic-curve-cryptography-vs-legacy-rsa)
   - 2.8 [Why GitHub Actions CI/CD + ShellCheck + Promtool](#28-why-github-actions-cicd--shellcheck--promtool)
3. [How I Built It: The Complete Engineering Journey (The "How")](#3-how-i-built-it-the-complete-engineering-journey-the-how)
   - 3.1 [Phase 1: Declarative Architecture & Idempotent Scripting Foundation](#31-phase-1-declarative-architecture--idempotent-scripting-foundation)
   - 3.2 [Phase 2: Linux RBAC, User Isolation & SGID Group Inheritance](#32-phase-2-linux-rbac-user-isolation--sgid-group-inheritance)
   - 3.3 [Phase 3: OpenSSH Cryptographic Hardening & PAM Controls](#33-phase-3-openssh-cryptographic-hardening--pam-controls)
   - 3.4 [Phase 4: Containerized Observability Microservices & Bridge Networking](#34-phase-4-containerized-observability-microservices--bridge-networking)
   - 3.5 [Phase 5: Metric Scrapes, PromQL Math & Proactive Alert Rules](#35-phase-5-metric-scrapes-promql-math--proactive-alert-rules)
   - 3.6 [Phase 6: Automated Checksummed Backups & Retention Pruning](#36-phase-6-automated-checksummed-backups--retention-pruning)
   - 3.7 [Phase 7: Test-Driven Quality Assurance (4 Suites, 29 Assertions, 100% Pass)](#37-phase-7-test-driven-quality-assurance-4-suites-29-assertions-100-pass)
   - 3.8 [Phase 8: Multi-Stage GitHub Actions CI/CD Quality Gates](#38-phase-8-multi-stage-github-actions-cicd-quality-gates)
   - 3.9 [Phase 9: Interactive Management Console (Port 8080)](#39-phase-9-interactive-management-console-port-8080)

### Part II: The Live Demonstration & Operational Manual
4. [Quick Start: One-Click Startup Checklist](#4-quick-start-one-click-startup-checklist)
5. [Master Dashboard & Port Directory](#5-master-dashboard--port-directory)
6. [The 5–10 Minute Live Presentation Flow](#6-the-510-minute-live-presentation-flow)
7. [Grafana Deep-Dive: Exact Clicks & What to Explain](#7-grafana-deep-dive-exact-clicks--what-to-explain)
8. [Prometheus Deep-Dive: Exact Clicks, Targets & Queries to Run](#8-prometheus-deep-dive-exact-clicks-targets--queries-to-run)
9. [SysOps Web Console (Port 8080): Interactive Click Guide](#9-sysops-web-console-port-8080-interactive-click-guide)
10. [Terminal Execution: Live CLI Commands to Run](#10-terminal-execution-live-cli-commands-to-run)
11. [High-Impact Interview Questions & Bulletproof Answers](#11-high-impact-interview-questions--bulletproof-answers)
12. [Troubleshooting Playbook (If Anything Fails During Demo)](#12-troubleshooting-playbook-if-anything-fails-during-demo)

---

# Part I: The Architectural Blueprint & Engineering Strategy

---

## 1. Why This Project Was Created & Who It Is For

### 1.1 The Real-World Industry Problem Statement
In production Linux server environments, manual administration and ad-hoc infrastructure configurations create severe, recurring operational failures:

1. **Configuration Drift & Snowflake Servers**:
   - Systems administrators frequently configure servers by typing unrecorded, interactive terminal commands (`useradd`, `mkdir`, `chmod`). Over time, no two servers have the same configuration, making disaster recovery impossible and horizontal scaling error-prone.
2. **Security Vulnerabilities in Default Configurations**:
   - Default Linux distributions leave OpenSSH configured with password authentication enabled, direct root login permitted (`PermitRootLogin yes`), unlimited brute-force attempts, and lax file permissions on `.ssh/` (`0777` or `0755`), creating immediate attack vectors.
3. **Observability Black Holes & Reactive Troubleshooting**:
   - When production servers fail, teams often find out only after users report downtime. Traditional monitoring is either absent, relies on primitive cron scripts that fill disk space, or is buried in expensive, closed-source SaaS platforms.
4. **Untested Infrastructure as Code**:
   - While software developers have unit tests and CI/CD pipelines, shell scripts and server configurations are rarely linted or tested, leading to scripts failing halfway through production execution.

### 1.2 Who This Project Is Built For
This platform was engineered for:
- **DevOps Engineers & Cloud Architects**: Needing a reproducible, battle-tested baseline for server provisioning and real-time observability.
- **Linux Systems Administrators**: Wanting to replace legacy manual runbooks with declarative, idempotent automation.
- **Site Reliability Engineers (SREs)**: Requiring proactive alerting on CPU saturation, memory exhaustion, disk growth trends, and service outages.
- **Technical Interviewers & Hiring Evaluators**: Looking to assess deep Linux internals, security hardening, systems observability, containerization, and automated testing rigor.

### 1.3 Key Project Objectives & Business Value
- **100% Idempotent Execution**: Any automation script can run once or 50 times consecutively, always converging to the exact desired state without duplicate accounts, permission corruption, or errors.
- **Zero-Touch Observability**: Containers spin up with pre-baked dashboards and alert rules loaded as code—zero manual UI clicking required.
- **Shift-Left Quality Assurance**: 29 automated unit and integration tests validate shell syntax, permission bits, SGID inheritance, and Docker configs before code reaches production.
- **Sub-Second Disaster Recovery**: Checksummed backup archives and declarative provisioning allow a destroyed server to be reconstituted from scratch in minutes.

---

## 2. Technology Stack Decisions & Deep Justifications (The "Why")

### 2.1 Complete Technology Comparison Matrix

| Layer | Selected Technology | Version | Industry Alternatives | Why This Technology Was Chosen |
| :--- | :--- | :--- | :--- | :--- |
| **Operating System** | Ubuntu 24.04 LTS (WSL2 / Server) | 24.04 (Noble) | RHEL 9, Debian 12, Alpine | Canonical's LTS standard; 5-year security support; native systemd; seamless WSL2 developer integration. |
| **Scripting Language** | GNU Bash | 5.2+ | Python 3, Ansible, Terraform | Native to every Linux kernel; zero external runtime dependencies; executes instantly on minimal base images. |
| **Static Analysis** | ShellCheck | Stable | Checkov, SonarQube | The de-facto POSIX/Bash static analysis standard; catches syntax traps, quoting pitfalls, and code smells. |
| **Container Engine** | Docker & Docker Compose | v2.x | Podman, Kubernetes, Containerd | Industry standard for multi-container services; isolated bridge networking; declarative YAML orchestration. |
| **Telemetry Exporter**| Prometheus Node Exporter | v1.7.0 | Telegraf, Datadog Agent, Collectd | Exposes kernel and OS metrics directly from `/proc` and `/sys` virtual filesystems with <0.1% CPU overhead. |
| **Time-Series DB** | Prometheus | v2.51.0 | InfluxDB, VictoriaMetrics, ELK | Pull-based scrape architecture; highly optimized TSDB; powerful PromQL query engine; native alert evaluation. |
| **Alerting Gateway**| Prometheus Alertmanager | v0.27.0 | PagerDuty, VictorOps, Grafana Alerting | Native integration with Prometheus; handles alert deduplication, grouping, rate-limiting, and routing. |
| **Data Visualization**| Grafana OSS | v10.4.0 | Kibana, Apache Superset, Datadog | World's premier observability UI; supports declarative dashboard and datasource provisioning as code. |
| **Cryptography** | OpenSSH / ED25519 | 9.6p1 | RSA-2048, RSA-4096, ECDSA | Modern 256-bit elliptic curve cryptography; faster signature generation; immune to timing and side-channel attacks. |
| **CI/CD Automation** | GitHub Actions | v4 | Jenkins, GitLab CI, CircleCI | Cloud-native, zero infrastructure management; runs linting, `promtool`, and test suites on every pull request. |

---

### 2.2 Why GNU Bash 5.2+ (vs Python / Ansible)
- **Zero Runtime Dependencies**: Python requires an interpreter, pip, and virtual environments; Ansible requires Python and SSH control nodes. Bash exists on **every single Linux server** from bare-metal servers to Alpine containers.
- **Native OS Primitive Manipulation**: Bash talks directly to Linux system calls, user management binaries (`useradd`, `usermod`, `groupadd`), permission bits (`chmod`, `chown`), and kernel interfaces without foreign function wrappers.
- **Idempotent Safety Controls**: Using strict execution flags (`set -euo pipefail`) and custom exit traps ensures that unhandled errors immediately halt execution instead of corrupting server state.

---

### 2.3 Why Prometheus TSDB (vs ELK Stack / Datadog / CloudWatch)
- **Pull vs. Push Model**: Prometheus pulls metrics from exporters over HTTP. If a target crashes, Prometheus immediately detects target unavailability (`up == 0`), whereas push systems suffer from silent drop-offs.
- **Resource Efficiency**: The ELK (Elasticsearch, Logstash, Kibana) stack requires gigabytes of JVM memory just to run. Prometheus is compiled in Go, uses a highly optimized block-based TSDB, and consumes fewer than 150 MB of RAM for host metrics.
- **Zero SaaS Lock-in & Cost**: Unlike Datadog or AWS CloudWatch which charge per metric host and query, Prometheus is completely open-source, private, and runs locally.

---

### 2.4 Why Grafana OSS (vs Custom Web UI / Kibana)
- **Declarative Provisioning**: Grafana allows dashboards and datasources to be written as code (JSON/YAML) inside Git. When the Grafana container boots, it reads `provisioning/dashboards/` and mounts them automatically without any manual clicking.
- **PromQL Native Rendering**: Grafana has built-in optimizations for Prometheus PromQL queries, providing smooth time-series interpolation, multi-core aggregation, and threshold alerting visualizers.

---

### 2.5 Why Node Exporter (Kernel-Level `/proc` & `/sys` Telemetry)
- Node Exporter does not run slow user-space scripts. Instead, it reads directly from the Linux virtual filesystems:
  - `/proc/stat` $\rightarrow$ CPU tick counters across modes (`user`, `system`, `idle`, `iowait`).
  - `/proc/meminfo` $\rightarrow$ Exact memory pools (`MemTotal`, `MemAvailable`, `Cached`, `Buffers`).
  - `/proc/net/dev` $\rightarrow$ Ingress/egress network packet and byte counters.
  - `/proc/diskstats` and `statfs` $\rightarrow$ Storage read/write I/O and partition utilization.
- It operates read-only (`:ro`), ensuring zero risk to the underlying host operating system.

---

### 2.6 Why Docker Compose v2 (vs Kubernetes / Bare-Metal)
- **Single-Node Simplicity**: For managing server-level infrastructure and edge instances, Kubernetes introduces massive operational complexity (etcd, control planes, networking plugins). Docker Compose provides isolated containers, declarative networking, and persistent volumes in a single, readable YAML file.
- **Container Isolation**: If Prometheus consumes memory or crashes, it cannot take down the host Linux server.
- **Fast Startup**: The entire 4-container stack boots in **less than 5 seconds**.

---

### 2.7 Why ED25519 Elliptic Curve Cryptography (vs Legacy RSA)
- **Security & Math**: ED25519 uses the Twisted Edwards curve (`Curve25519`). A 256-bit ED25519 key provides security equivalent to a 3072-bit RSA key, but with vastly shorter keys and faster signature verification.
- **Side-Channel Attack Immunity**: ED25519 is specifically designed to perform all operations in constant time, making it mathematically immune to cache-timing attacks that target RSA keys.

---

### 2.8 Why GitHub Actions CI/CD + ShellCheck + Promtool
- **Shift-Left Security**: Catching a syntax error or an unquoted variable during `git push` costs 0 minutes of downtime. Catching it in production during an incident can crash an entire cluster.
- **Multi-Stage Validation**:
  - Stage 1: `ShellCheck` audits all `.sh` scripts.
  - Stage 2: `promtool check config` and `promtool check rules` validate Prometheus configurations.
  - Stage 3: Master automated test suite (`tests/run_tests.sh`) runs inside an isolated Ubuntu runner.

---

# 3. How I Built It: The Complete Engineering Journey (The "How")

Here is the systematic, step-by-step methodology followed to build this platform from ground zero:

```mermaid
flowchart TD
    P1["Phase 1: Shell Foundation\n(common.sh, error traps, logging)"] --> P2["Phase 2: RBAC & SGID\n(users.conf, directories.conf, chmod 2775)"]
    P2 --> P3["Phase 3: SSH Hardening\n(ED25519, disable root, sshd_config.d)"]
    P3 --> P4["Phase 4: Docker Architecture\n(Compose v2, bridge network, ro mounts)"]
    P4 --> P5["Phase 5: Telemetry & PromQL\n(Node Exp, TSDB, 6 alert rules)"]
    P5 --> P6["Phase 6: Backup Automation\n(tar, SHA-256, 5-gen retention)"]
    P6 --> P7["Phase 7: Test Automation\n(4 test suites, 29 assertions)"]
    P7 --> P8["Phase 8: CI/CD Pipeline\n(GitHub Actions, ShellCheck, promtool)"]
    P8 --> P9["Phase 9: SysOps Console\n(Modern UI, telemetry simulator)"]
```

---

### 3.1 Phase 1: Declarative Architecture & Idempotent Scripting Foundation
1. **Engineered Shared Library (`scripts/common.sh`)**:
   - Implemented strict error handling: `set -euo pipefail`.
   - Created standardized ISO-8601 logging functions: `log_info`, `log_warn`, `log_error`, and `log_success`.
   - Designed automated trap handlers: `trap 'error_handler $? $LINENO' ERR` to capture exact line numbers of failures.
   - Built privilege validation (`check_root`) to ensure mutating scripts only execute under authorized `sudo` contexts.
2. **Built Simulation & Idempotency Engine**:
   - Implemented `--dry-run` to preview changes without modifying OS state.
   - Implemented `--check` to audit existing configuration drift against declarative baselines.

---

### 3.2 Phase 2: Linux RBAC, User Isolation & SGID Group Inheritance
1. **Declarative Configuration Files**:
   - Created `config/users.conf` defining accounts (`linuxadmin`, `devuser`, `audituser`), their primary groups, shells, and supplementary permissions.
   - Created `config/directories.conf` defining paths, owners, groups, and octal permission modes.
2. **Solved Team Collaboration with SGID (`chmod 2775`)**:
   - In shared directories (`/opt/linux-admin-monitoring/shared`), standard Linux permissions cause newly created files to take the author's primary group, blocking teammates.
   - I applied the **Set-GID bit (`chmod 2775`)**:
     ```bash
     chmod 2775 /opt/linux-admin-monitoring/shared
     ```
   - **Result**: Every file created inside this folder automatically inherits the `sysadmins` group, enabling seamless team collaboration without permission friction.

---

### 3.3 Phase 3: OpenSSH Cryptographic Hardening & PAM Controls
1. **Engineered Drop-In Security Configuration**:
   - Created `/etc/ssh/sshd_config.d/99-security-hardening.conf` (Ubuntu 24.04 modular sshd standard):
     - `PermitRootLogin no`: Eliminates brute-forcing the administrative root account.
     - `PasswordAuthentication no`: Mandates cryptographic key-pair authentication.
     - `PubkeyAuthentication yes`: Enables modern public-key cryptography.
     - `MaxAuthTries 3`: Drops connections after 3 bad attempts, stopping automated dictionary attacks.
     - `X11Forwarding no`: Prevents malicious graphical session hijacking.
2. **Enforced Strict Filesystem Permissions**:
   - Validated that `~/.ssh` is strictly `0700` (read/write/execute by owner only).
   - Validated that `authorized_keys` is strictly `0600` (read/write by owner only).

---

### 3.4 Phase 4: Containerized Observability Microservices & Bridge Networking
1. **Orchestrated Multi-Container Stack (`monitoring/docker-compose.yml`)**:
   - Created an isolated user-defined Docker bridge network: `linux_admin_monitoring_network`.
   - Provisioned 4 microservices:
     - `prometheus` (`prom/prometheus:v2.51.0`) on port `9090`.
     - `node-exporter` (`prom/node-exporter:v1.7.0`) on port `9100`.
     - `grafana` (`grafana/grafana-oss:10.4.0`) on port `3000`.
     - `alertmanager` (`prom/alertmanager:v0.27.0`) on port `9093`.
2. **Enforced Read-Only Host Security**:
   - Mounted host telemetry filesystems in read-only mode:
     ```yaml
     volumes:
       - /proc:/host/proc:ro
       - /sys:/host/sys:ro
       - /:/rootfs:ro
     ```
   - This ensures containers can inspect host telemetry without any capability to write or alter host system files.

---

### 3.5 Phase 5: Metric Scrapes, PromQL Math & Proactive Alert Rules
1. **Configured Scrape Pipeline (`monitoring/prometheus/prometheus.yml`)**:
   - Global scrape and evaluation interval set to `15s`.
   - Configured active targets for `node-exporter`, `alertmanager`, and `prometheus`.
2. **Derived Core PromQL Mathematical Calculations**:
   - **CPU Usage**:
     ```promql
     100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[2m])) * 100)
     ```
   - **Memory Usage**:
     ```promql
     (1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100
     ```
3. **Authored 6 Production Alert Rules (`monitoring/prometheus/rules/alerts.yml`)**:
   - `HighCPUUsage`: Warns when CPU exceeds 85% for 2 minutes.
   - `HighMemoryUsage`: Warns when RAM exceeds 85% for 2 minutes.
   - `HighDiskUsage`: Critical alert when root filesystem exceeds 80% for 5 minutes.
   - `DiskWillFillIn4Hours`: Uses `predict_linear()` to mathematically forecast disk exhaustion.
   - `SystemLoadHigh`: Alerts when 1-minute load exceeds $2 \times \text{CPU cores}$.
   - `NodeExporterDown`: Critical alert if telemetry exporter stops reporting for 1 minute.
   - Each rule includes actionable operational runbooks with CLI commands.

---

### 3.6 Phase 6: Automated Checksummed Backups & Retention Pruning
1. **Engineered Automated Packaging (`scripts/backup.sh`)**:
   - Archives managed configurations into timestamped tarballs: `backups/backup-<timestamp>.tar.gz`.
   - **Security Exclusion Filter**: Implemented explicit exclusion flags preventing SSH private keys (`id_rsa`, `id_ed25519`, `*.key`, `*.pem`) from ever being packaged.
2. **Computed Cryptographic Checksums**:
   - Generates SHA-256 digest files: `backup-<timestamp>.tar.gz.sha256`.
   - Executes automatic decompression and digest verification immediately after creation.
3. **Enforced 5-Generation Retention Policy**:
   - Implemented FIFO pruning logic: counts total archives and removes oldest backups when count exceeds 5, preventing disk exhaustion.

---

### 3.7 Phase 7: Test-Driven Quality Assurance (4 Suites, 29 Assertions, 100% Pass)
Built an automated test suite (`tests/run_tests.sh`) evaluating 29 assertions across 4 distinct test suites:
1. `tests/test_provision.sh` (10 tests):
   - Syntax validation (`bash -n`), configuration existence, user/group validation, `--help`, and `--dry-run` exit codes.
2. `tests/test_health_check.sh` (10 tests):
   - Syntax validation, `--help` return codes, threshold compliance, and structured JSON schema validation.
3. `tests/test_permissions.sh` (9 tests):
   - Executable script permissions, SGID bit retention (`2775`), group inheritance verification, SSH `0700`/`0600` rules, and private key exclusion in backups.
4. `monitoring/docker-compose.yml` validation:
   - Evaluates YAML syntax and network configurations.

---

### 3.8 Phase 8: Multi-Stage GitHub Actions CI/CD Quality Gates
Constructed `.github/workflows/ci.yml` with 3 parallel quality stages:
1. **Stage 1 (Linting & Static Analysis)**: Runs `ShellCheck` and `yamllint`.
2. **Stage 2 (Prometheus Config Validation)**: Runs official Prometheus `promtool check config` and `promtool check rules`.
3. **Stage 3 (Automated Integration Testing)**: Boots an isolated Ubuntu runner and executes `tests/run_tests.sh`.

---

### 3.9 Phase 9: Interactive Management Console (Port 8080)
1. Created a modern, glassmorphic management dashboard (`web/`) with Vanilla HTML5, CSS3, and JavaScript.
2. Built real-time simulated telemetry feeds, live command terminals, RBAC viewers, container status cards, and the 11 integrated operational guides.

---

# Part II: The Live Demonstration & Operational Manual

---

## 4. Quick Start: One-Click Startup Checklist

Before you begin your presentation, run these quick commands to ensure all services are warm and healthy:

### Step 4.1: Ensure Docker Monitoring Stack is Running
Open **PowerShell** in the project directory and verify the containers:
```powershell
docker ps
```
You should see 4 active containers: `grafana`, `prometheus`, `node-exporter`, and `alertmanager`.  
*If they are not running, start them immediately:*
```powershell
cd monitoring
docker compose up -d
cd ..
```

### Step 4.2: Launch the Web Management Console (Port 8080)
In **PowerShell**, run:
```powershell
python -m http.server 8080 --directory web
```
*(Leave this running in the background).*

### Step 4.3: Open Browser Tabs in Advance
Open your browser (Chrome/Edge) with these 4 tabs pre-loaded in this exact order:
1. **Tab 1 - Web Console**: [http://localhost:8080](http://localhost:8080)
2. **Tab 2 - Grafana**: [http://localhost:3000](http://localhost:3000)
3. **Tab 3 - Prometheus Targets**: [http://localhost:9090/targets](http://localhost:9090/targets)
4. **Tab 4 - Prometheus Rules**: [http://localhost:9090/rules](http://localhost:9090/rules)

---

## 5. Master Dashboard & Port Directory

| Service / Tool | Local URL | Default Login | Purpose |
| :--- | :--- | :--- | :--- |
| **SysOps Web Console** | [http://localhost:8080](http://localhost:8080) | *No Login* | Single pane of glass for telemetry, terminal simulation, RBAC, and guides |
| **Grafana Dashboard** | [http://localhost:3000](http://localhost:3000) | `admin` / `admin` | Real-time interactive charts for CPU, RAM, Disk, Load, Network |
| **Prometheus Server** | [http://localhost:9090](http://localhost:9090) | *No Login* | Time-series database, PromQL metric browser |
| **Prometheus Targets** | [http://localhost:9090/targets](http://localhost:9090/targets) | *No Login* | Health verification of scraping endpoints (3/3 UP) |
| **Prometheus Rules** | [http://localhost:9090/rules](http://localhost:9090/rules) | *No Login* | 6 pre-configured alerting rules for infrastructure bottlenecks |
| **Alertmanager** | [http://localhost:9093](http://localhost:9093) | *No Login* | Alert grouping, routing, and notification dispatching |
| **Node Exporter** | [http://localhost:9100/metrics](http://localhost:9100/metrics) | *No Login* | Raw Linux kernel metric exporter |

---

## 6. The 5–10 Minute Live Presentation Flow

Follow this chronological presentation script. It balances high-level architecture with live practical proof.

```text
+-----------------------------------------------------------------------------------+
| 0:00 - 1:00 | Phase 1: Elevator Pitch & Architecture Overview                     |
| 1:00 - 3:00 | Phase 2: Live Grafana Observability Dashboard Demo                  |
| 3:00 - 4:30 | Phase 3: Prometheus Targets, Alert Rules & PromQL Evaluation        |
| 4:30 - 6:30 | Phase 4: SysOps Interactive Web Console & Command Terminal         |
| 6:30 - 8:30 | Phase 5: Terminal Execution (Tests, Provisioning, Backup, SSH)      |
| 8:30 - 10:00| Phase 6: Multi-Stage CI/CD & Final Wrap-Up                          |
+-----------------------------------------------------------------------------------+
```

### Phase 1: Elevator Pitch (What to Say)
> *"Hello! Today I am presenting my Automated Linux Server Provisioning, Observability, and CI/CD Platform.*  
> *In production environments, manual server setup causes configuration drift, security holes like root password logins, and silent performance crashes due to a lack of telemetry.*  
> *To solve this, I engineered an end-to-end DevOps platform featuring declarative, idempotent Bash provisioning, SGID permission structures, hardened OpenSSH with ED25519 cryptography, and a containerized Prometheus and Grafana monitoring stack backed by a 100% passing automated test suite."*

---

## 7. Grafana Deep-Dive: Exact Clicks & What to Explain

This is the centerpiece of your visual demonstration.

### Step 7.1: Access and Login
1. Navigate to: `http://localhost:3000`
2. **If the Login screen appears**:
   - Username: `admin`
   - Password: `admin`
   - Click **Log in**.
   - If prompted with *"Change your password"*, click **Skip** (bottom left of modal).

### Step 7.2: Open the Pre-Provisioned Dashboard
1. On the left sidebar, click the **Dashboards** icon (looks like 4 squares or grid).
2. Look for the **Infrastructure** folder.
3. Click on **Linux Server Administration & Infrastructure Metrics**.
   - *Direct Shortcut URL*: [http://localhost:3000/d/linux-system-metrics/d1fc9d79-770c-5c7c-8921-01c473bde9eb](http://localhost:3000/d/linux-system-metrics/d1fc9d79-770c-5c7c-8921-01c473bde9eb)

### Step 7.3: Set Dynamic Live Auto-Refresh (Key Visual Trick!)
1. In the **top-right corner**, look for the time range dropdown (defaults to *Last 6 hours* or *Last 30 minutes*).
2. Click it and select **Last 5 minutes** or **Last 15 minutes**.
3. Right next to the time range, click the refresh dropdown (circular arrows) and set it to **5s** (every 5 seconds).
4. **Why this matters**: As you speak, the charts will live-pulse and stream live data, immediately showing the interviewer that it is connected to real-time hardware telemetry!

### Step 7.4: Walk Through the Dashboard Panels (Click & Explain)

Point your mouse cursor to each panel and explain:

#### Panel 1: Top Stat Gauges
- **CPU Busy %**: *"Here we see live CPU utilization calculated via PromQL from idle time. It turns yellow above 75% and red above 85%."*
- **RAM Used %**: *"Displays active physical memory consumption, calculated by subtracting MemAvailable from MemTotal."*
- **Root Disk Used %**: *"Tracks the root partition storage. Notice it alerts if usage exceeds 80%."*
- **System Load Average**: *"Displays 1-minute, 5-minute, and 15-minute load averages against our available CPU cores."*

#### Panel 2: CPU Usage Breakdown (Time-Series Graph)
- Hover over the lines.
- *"This PromQL graph breaks down CPU cycles into User space, System kernel time, and I/O Wait, allowing us to immediately distinguish between compute-heavy tasks and storage bottlenecks."*

#### Panel 3: Memory Distribution (Stacked Area Graph)
- Point to the layers: **Used**, **Cached**, and **Buffers**.
- *"Linux efficiently uses free RAM for page caching. Our metric isolates true process memory from cached memory, preventing false positive low-memory alerts."*

#### Panel 4: Root Filesystem Storage
- *"Tracks the volume growth on `/`. Prometheus evaluates a predictive linear algorithm here that warns us if the disk is on track to fill up within 4 hours."*

#### Panel 5: Network Traffic (eth0)
- *"Visualizes ingress (rx) and egress (tx) bandwidth in kilobytes per second across the virtual interface."*

### Step 7.5: Show the Auto-Provisioned Datasource (DevOps Credibility!)
1. In the left sidebar, click **Administration** (gear icon) -> **Data sources**.
2. Click on **Prometheus**.
3. Scroll down and click **Save & test**.
4. You will see a green checkmark banner: *"Successfully queried the Prometheus API."*
5. **Say**: *"Everything is provisioned as code using YAML files under `monitoring/grafana/provisioning/`, meaning in a Disaster Recovery scenario, this entire monitoring stack can be spun up from zero in under 30 seconds."*

---

## 8. Prometheus Deep-Dive: Exact Clicks, Targets & Queries to Run

Now switch to the Prometheus browser tab (`http://localhost:9090`).

### Step 8.1: Show Active Scrape Targets (100% Up)
1. Click **Status** in the top navigation bar -> Select **Targets**.
   - URL: `http://localhost:9090/targets`
2. **What to show**:
   - You will see 3 target pools:
     - `node-exporter (1/1 up)` -> `http://node-exporter:9100/metrics`
     - `alertmanager (1/1 up)` -> `http://alertmanager:9093/metrics`
     - `prometheus (1/1 up)` -> `http://localhost:9090/metrics`
3. **What to say**:
   - *"Our Prometheus server scrapes all 3 services every 15 seconds. All endpoints are in the 'UP' state with 0 dropped scrapes."*

### Step 8.2: Show Pre-Configured Alerting Rules
1. Click **Alerts** in the top navigation bar (or **Status** -> **Rules**).
   - URL: `http://localhost:9090/rules`
2. Show the rule group: `linux_system_alerts` (from `alerts.yml`).
3. Point out these 6 rules:
   - `HighCPUUsage` (Fires if CPU > 85% for 2m)
   - `HighMemoryUsage` (Fires if RAM > 85% for 2m)
   - `HighDiskUsage` (Fires if Disk > 80% for 5m)
   - `DiskWillFillIn4Hours` (Uses `predict_linear()` PromQL function)
   - `SystemLoadHigh` (Fires if 1m load exceeds 2x CPU core count)
   - `NodeExporterDown` (Critical alert if metric agent stops responding for 1m)
4. **What to say**:
   - *"Each alert is paired with an actionable operational runbook annotation directing the on-call engineer to specific commands like `htop`, `du -sh`, or `docker compose ps`."*

### Step 8.3: Live PromQL Query Execution
1. Click **Graph** in the top navigation bar.
2. In the Expression box, type:
   ```promql
   node_load1
   ```
3. Click the blue **Execute** button.
4. Click the **Graph** tab (next to Table) to view the live time-series wave.
5. *Bonus query to impress*:
   ```promql
   100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[2m])) * 100)
   ```
   Click **Execute** to show the live host CPU usage calculation in real-time.

---

## 9. SysOps Web Console (Port 8080): Interactive Click Guide

Switch to Tab 1: [http://localhost:8080](http://localhost:8080).

The Web Console provides an interactive visual dashboard of the entire project:

### Click 1: "Dashboard Overview" Tab
- Shows live system resource cards with color-coded progress bars (CPU, RAM, Disk).
- Top right shows: `Ubuntu 24.04 LTS (WSL2) • Operational`.
- Click the button: **"Execute Health Diagnostic"** to simulate real-time telemetry refreshes.

### Click 2: "Command Terminal" Tab (Interactive Simulator)
- On the sidebar, click **Command Terminal**.
- Notice the pre-configured quick command buttons at the top:
  - Click `health-check.sh` -> watch formatted diagnostic output stream into the terminal box.
  - Click `provision.sh --dry-run` -> watch idempotent user/group creation simulation.
  - Click `backup.sh` -> watch tarball creation and SHA256 checksum generation.
  - Click `ssh-setup.sh --check` -> watch SSH port 22 verification.

### Click 3: "RBAC & Permissions" Tab
- On the sidebar, click **RBAC & Permissions**.
- Shows:
  - Managed Users: `linuxadmin` (sysadmins, sudo), `devuser` (developers), `audituser` (auditors).
  - Directory Permissions Table:
    - `/opt/linux-admin-monitoring/shared` with permission `2775` (SGID bit active).
    - Explain: *"Notice the SGID bit (`chmod 2775`). Any file created in this directory automatically inherits the `sysadmins` group, eliminating cross-developer permission friction."*

### Click 4: "Prometheus & Alerts" Tab
- On the sidebar, click **Prometheus & Alerts**.
- Displays the active scrape target cards and all 6 alert threshold rules with direct launch buttons.

### Click 5: "Docker Containers" Tab
- On the sidebar, click **Docker Containers**.
- Shows the 4 microservices with container images, ports, network (`monitoring-network`), and volume mappings.

### Click 6: "Backup & Integrity" Tab
- On the sidebar, click **Backup & Integrity**.
- Shows the backup history table with file sizes, timestamps, and SHA-256 verification status.

---

## 10. Terminal Execution: Live CLI Commands to Run

When an interviewer says: *"Can you show me the code or run something in the terminal?"*, open your terminal in the project directory and run these commands:

### Command 1: Run the Complete Master Test Suite (Highest Impact!)
```bash
# In WSL2 Ubuntu:
./tests/run_tests.sh
```
*Expected Result*:
- Runs 4 test suites: `test_provision.sh`, `test_health_check.sh`, `test_permissions.sh`, and `docker-compose.yml`.
- Outputs **29 PASS assertions** with 0 failures (**100% Pass Rate**).
- **Say**: *"I believe in test-driven infrastructure. We validate script syntax, permission bits, JSON schemas, and container configs automatically before deployment."*

### Command 2: Execute Provisioning in Dry-Run Mode
```bash
./scripts/provision.sh --dry-run
```
*Expected Result*:
- Discovers the system environment (Ubuntu 24.04, 8 cores, IP, memory).
- Checks user and group existence idempotently.
- Displays `[DRY-RUN] Would execute:...` safely without needing root privileges.

### Command 3: Execute Live System Health Check
```bash
# Human-readable report:
./scripts/health-check.sh

# Structured JSON export (for automated monitoring):
./scripts/health-check.sh --json
```
*Expected Result*:
- Evaluates CPU, RAM, Disk, and Listening Ports against defined thresholds.
- Outputs `[SUCCESS] System is HEALTHY`.

### Command 4: Run Automated Backup with SHA-256 Checksum
```bash
./scripts/backup.sh
```
*Expected Result*:
- Packages configuration files into `backups/backup-<timestamp>.tar.gz`.
- Generates and verifies a SHA256 checksum file.
- Enforces backup retention policy (automatically prunes older backups beyond 5 generations).
- Excludes private keys (`id_rsa`, `id_ed25519`) from archives for security.

### Command 5: Verify SSH Hardening & Port Binding
```bash
./scripts/ssh-setup.sh --check
```
*Expected Result*:
- Verifies OpenSSH server version, active systemd service, and port 22 listening state.

---

## 11. High-Impact Interview Questions & Bulletproof Answers

| Interviewer Question | Bulletproof Technical Answer |
| :--- | :--- |
| **"What makes your provisioning script idempotent?"** | *"The script tests existing state before executing any mutating command. It uses `getent group <name>` before calling `groupadd`, `id -u <name>` before calling `useradd`, and checks file permissions before applying `chmod`. Running it once or a hundred times produces the exact same system state with zero duplicate accounts or errors."* |
| **"Why did you use SGID (`chmod 2775`) on the shared directory?"** | *"Without SGID, when User A creates a file, it gets User A's primary group, preventing User B from modifying it. With SGID mode `2775`, the Linux kernel forces all newly created files and subdirectories to inherit the parent directory's group ownership (`sysadmins`), ensuring seamless team collaboration without permission errors."* |
| **"Why Prometheus and Grafana instead of a basic Python script?"** | *"A custom script lacks time-series indexing, aggregation functions, and scalable retention. Prometheus provides an enterprise time-series database with sub-second scraping, an expressive query engine (PromQL), and built-in Alertmanager integration. Grafana allows declarative dashboard provisioning via code, giving teams immediate visualization without manual UI setup."* |
| **"How do you secure SSH in this platform?"** | *"We deploy a drop-in security configuration (`99-security-hardening.conf`). We disable direct root logins (`PermitRootLogin no`), enforce public-key authentication while disabling passwords, limit authentication attempts to 3 (`MaxAuthTries 3`) to mitigate brute-force attacks, and mandate ED25519 elliptic-curve keys with strict `0700` and `0600` permissions on `.ssh` and `authorized_keys`."* |
| **"How is CI/CD integrated into your infrastructure code?"** | *"We have a multi-stage GitHub Actions workflow (`ci.yml`) that triggers on every commit. It runs ShellCheck static analysis to catch shell bugs, `yamllint` on Docker Compose and Alertmanager configurations, Prometheus `promtool` to check alert rules for syntax errors, and runs our automated test suite in an isolated Ubuntu runner."* |

---

## 12. Troubleshooting Playbook (If Anything Fails During Demo)

Keep these quick fixes handy in case a service stops during your presentation:

### Issue A: Grafana (`http://localhost:3000`) is Not Opening
- **Cause**: Docker container might be stopped.
- **Fix**: Open PowerShell and run:
  ```powershell
  cd "c:\Users\Admin\Desktop\Linux Administration Project\monitoring"
  docker compose up -d
  ```
- Verify: `docker compose ps` -> ensure `grafana` is Up.

### Issue B: Prometheus Scrape Target is "DOWN"
- **Cause**: `node-exporter` container may have crashed or port 9100 conflict.
- **Fix**:
  ```powershell
  docker compose restart node-exporter
  ```

### Issue C: Web Console (`http://localhost:8080`) Returns "Connection Refused"
- **Cause**: Python HTTP server process terminated.
- **Fix**: Open PowerShell and restart:
  ```powershell
  cd "c:\Users\Admin\Desktop\Linux Administration Project"
  python -m http.server 8080 --directory web
  ```

### Issue D: WSL Bash Script Shows "Command not found" or Line Ending Errors
- **Cause**: Windows CRLF line endings converted into shell scripts.
- **Fix**: In WSL Ubuntu:
  ```bash
  sed -i -e 's/\r$//' scripts/*.sh tests/*.sh
  chmod +x scripts/*.sh tests/*.sh
  ```

---

## 🎯 Summary Checklist for Presenting to Someone

- [ ] **Tab 1 Ready**: Web Console at `http://localhost:8080`
- [ ] **Tab 2 Ready**: Grafana at `http://localhost:3000` set to *Last 5m* with *5s auto-refresh*
- [ ] **Tab 3 Ready**: Prometheus at `http://localhost:9090/targets` (showing 3/3 UP)
- [ ] **Terminal Ready**: In project root with `./tests/run_tests.sh` pre-tested (29/29 Pass)
- [ ] **Follow the 6-Phase Script**: Start with the 60-second pitch, show Grafana visual charts, show Prometheus alerts, run the automated tests, and conclude with the CI/CD pipeline!
