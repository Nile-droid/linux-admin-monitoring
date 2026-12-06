# Essential Linux Systems Administration & DevOps Command Cheatsheet

A practical reference guide detailing critical commands used in this project with technical explanations, rationale, and expected outputs.

---

## 1. User & Group Administration

### `id`
- **COMMAND**: `id <username>`
- **WHAT**: Prints real and effective user ID (UID), primary group ID (GID), and all supplementary group memberships for a specified user.
- **WHY**: Used to verify whether a user was created with the correct UID, primary group, and supplementary groups (e.g., `sudo`).
- **HOW**: `id linuxadmin`
- **EXPECTED OUTPUT**:
  ```text
  uid=1004(linuxadmin) gid=1006(sysadmins) groups=1006(sysadmins),27(sudo)
  ```

---

### `getent`
- **COMMAND**: `getent <database> <key>`
- **WHAT**: Queries Name Service Switch (NSS) configuration databases (e.g., `passwd`, `group`, `hosts`, `services`).
- **WHY**: Provides an idempotent and robust way to check if a user or group exists across both local files (`/etc/passwd`) and network directory services (LDAP/NIS).
- **HOW**: `getent group sysadmins`
- **EXPECTED OUTPUT**:
  ```text
  sysadmins:x:1006:linuxadmin
  ```

---

### `useradd`
- **COMMAND**: `useradd [options] <username>`
- **WHAT**: Low-level utility for creating a new user account.
- **WHY**: Automates user account creation with customized home directories, default shells, and primary group assignments in provisioning scripts.
- **HOW**: `sudo useradd -m -d /home/devuser -s /bin/bash -g developers -c "Application Developer" devuser`
- **EXPECTED OUTPUT**: Silent success (exit code `0`).

---

### `usermod`
- **COMMAND**: `usermod -aG <group1,group2> <username>`
- **WHAT**: Modifies a user's system account settings.
- **WHY**: Appends supplementary groups to a user without removing their existing memberships (`-a` for append, `-G` for supplementary groups).
- **HOW**: `sudo usermod -aG sudo linuxadmin`
- **EXPECTED OUTPUT**: Silent success (exit code `0`).

---

## 2. Permissions, Ownership & Special Bits

### `chmod`
- **COMMAND**: `chmod <mode> <path>`
- **WHAT**: Changes file system access mode (permissions) using octal or symbolic notation.
- **WHY**: Enforces security policies, grants execute permissions to scripts, sets restrictive modes (`0700`/`0600`) on SSH keys, and sets special bits (`2775` SGID).
- **HOW**: `chmod 2775 /opt/linux-admin-monitoring/shared`
- **EXPECTED OUTPUT**: Silent success (exit code `0`).

---

### `chown`
- **COMMAND**: `chown <owner>:<group> <path>`
- **WHAT**: Changes the user and group ownership of files or directories.
- **WHY**: Ensures managed directories belong to designated service accounts or team groups.
- **HOW**: `sudo chown linuxadmin:sysadmins /opt/linux-admin-monitoring/shared`
- **EXPECTED OUTPUT**: Silent success (exit code `0`).

---

### `stat`
- **COMMAND**: `stat -c '<format>' <path>`
- **WHAT**: Displays detailed file or file system status, timestamps, inode numbers, and raw octal permissions.
- **WHY**: Used in automated test suites and scripts to programmatically assert exact octal permission bits and user/group ownerships.
- **HOW**: `stat -c '%a %U:%G' /opt/linux-admin-monitoring/shared`
- **EXPECTED OUTPUT**:
  ```text
  2775 linuxadmin:sysadmins
  ```

---

## 3. System Telemetry & Diagnostics

### `free`
- **COMMAND**: `free -m`
- **WHAT**: Displays total, used, free, shared, buffer/cache, and available physical memory and swap in megabytes.
- **WHY**: Quick assessment of system memory health and memory pressure.
- **HOW**: `free -m`
- **EXPECTED OUTPUT**:
  ```text
                 total        used        free      shared  buff/cache   available
  Mem:            3834         526        2847          12         460        3307
  Swap:           1024           0        1024
  ```

---

### `df`
- **COMMAND**: `df -h /`
- **WHAT**: Displays filesystem disk space usage for the root mount in human-readable units (GB/MB).
- **WHY**: Used by health check scripts to detect disk filling conditions before services crash.
- **HOW**: `df -h /`
- **EXPECTED OUTPUT**:
  ```text
  Filesystem      Size  Used Avail Use% Mounted on
  /dev/sdd       1007G   11G  946G   2% /
  ```

---

### `ss`
- **COMMAND**: `ss -tuln`
- **WHAT**: Investigates active TCP and UDP listening sockets and numerical port bindings (`-t` TCP, `-u` UDP, `-l` listening, `-n` numerical).
- **WHY**: Replaces legacy `netstat` to quickly verify if services (SSH :22, Prometheus :9090, Grafana :3000) are actively listening.
- **HOW**: `ss -tuln | grep -E ':(22|3000|9090|9100)'`
- **EXPECTED OUTPUT**:
  ```text
  tcp   LISTEN 0      4096         0.0.0.0:3000       0.0.0.0:*
  tcp   LISTEN 0      4096         0.0.0.0:9090       0.0.0.0:*
  tcp   LISTEN 0      4096         0.0.0.0:9100       0.0.0.0:*
  tcp   LISTEN 0      128          0.0.0.0:22         0.0.0.0:*
  ```

---

## 4. SSH & Security

### `ssh-keygen`
- **COMMAND**: `ssh-keygen -t ed25519 -C "<comment>" -f <output_file>`
- **WHAT**: Generates an asymmetric cryptographic key pair using the modern ED25519 elliptic curve algorithm.
- **WHY**: Creates passwordless, highly secure credentials for SSH server access.
- **HOW**: `ssh-keygen -t ed25519 -C "admin@linux-server" -f ~/.ssh/id_ed25519`
- **EXPECTED OUTPUT**:
  ```text
  Generating public/private ed25519 key pair.
  Your identification has been saved in ~/.ssh/id_ed25519
  Your public key has been saved in ~/.ssh/id_ed25519.pub
  ```

---

### `sshd -t`
- **COMMAND**: `sshd -t`
- **WHAT**: Tests the syntax and configuration validity of `/etc/ssh/sshd_config` and drop-in configuration files.
- **WHY**: Prevents accidental SSH lockout by validating configuration changes before reloading the active daemon.
- **HOW**: `sudo sshd -t`
- **EXPECTED OUTPUT**: Silent success if valid (exit code `0`); returns line numbers and error details if invalid.

---

## 5. Docker & Container Orchestration

### `docker compose up -d`
- **COMMAND**: `docker compose up -d`
- **WHAT**: Builds, creates, and starts containers defined in `docker-compose.yml` in detached (background) mode.
- **WHY**: Launches the entire monitoring stack (Prometheus, Node Exporter, Grafana, Alertmanager) with a single command.
- **HOW**: `cd monitoring && docker compose up -d`
- **EXPECTED OUTPUT**:
  ```text
  [+] Running 4/4
   ✔ Container alertmanager   Started
   ✔ Container prometheus     Started
   ✔ Container node-exporter  Started
   ✔ Container grafana        Started
  ```

---

### `docker compose ps`
- **COMMAND**: `docker compose ps`
- **WHAT**: Lists the status, uptime, health, and exposed ports of containers managed by the current Compose project.
- **WHY**: Validates container health and port bindings during health checks.
- **HOW**: `cd monitoring && docker compose ps`
- **EXPECTED OUTPUT**:
  ```text
  NAME            IMAGE                        COMMAND                  STATUS
  alertmanager    prom/alertmanager:v0.27.0    "/bin/alertmanager …"    Up (healthy)
  grafana         grafana/grafana-oss:10.4.0   "/run.sh"                Up (healthy)
  node-exporter   prom/node-exporter:v1.7.0    "/bin/node_exporter …"   Up
  prometheus      prom/prometheus:v2.51.0      "/bin/prometheus …"      Up (healthy)
  ```

---

## 6. Archiving & Checksums

### `tar`
- **COMMAND**: `tar -czf <archive.tar.gz> -C <dir> <items>`
- **WHAT**: Creates a gzip-compressed tape archive (`-c` create, `-z` gzip, `-f` file name, `-C` change directory).
- **WHY**: Backs up project configurations, scripts, and documentation into a single portable file.
- **HOW**: `tar -czf backup.tar.gz -C /opt/linux-admin-monitoring config scripts docs`
- **EXPECTED OUTPUT**: Silent success (creates file).

---

### `sha256sum`
- **COMMAND**: `sha256sum <file>` / `sha256sum -c <checksum_file>`
- **WHAT**: Computes and verifies SHA-256 cryptographic message digests.
- **WHY**: Guarantees backup archive integrity, detecting file corruption or unauthorized tampering.
- **HOW**: `sha256sum -c backup.tar.gz.sha256`
- **EXPECTED OUTPUT**:
  ```text
  backup.tar.gz: OK
  ```
