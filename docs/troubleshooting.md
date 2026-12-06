# Operational Troubleshooting & Diagnostics Playbook

This playbook provides actionable, command-based troubleshooting procedures for resolving common Linux administration, SSH, Docker, and monitoring failures.

---

## 1. Permission Denied & Script Execution Errors

### Symptom: `bash: ./scripts/provision.sh: Permission denied`
- **Root Cause**: The script file lacks the executable (`x`) permission bit.
- **Diagnostic Command**: `ls -l scripts/provision.sh`
- **Resolution**:
  ```bash
  chmod +x scripts/*.sh tests/*.sh
  ```

### Symptom: `This script requires administrative privileges (root / sudo)`
- **Root Cause**: The script attempted to modify `/etc/passwd`, create groups, or configure permissions without root UID (`EUID != 0`).
- **Resolution**:
  ```bash
  sudo ./scripts/provision.sh
  ```

---

## 2. Windows CRLF vs. Linux LF Line Ending Issues

### Symptom: `bash: ./scripts/provision.sh: /bin/bash^M: bad interpreter: No such file or directory` or syntax errors on empty lines
- **Root Cause**: Files created or saved on Windows editors (like VS Code or Notepad) may use Carriage Return + Line Feed (`\r\n`) line endings instead of Unix Line Feed (`\n`).
- **Diagnostic Command**: `file scripts/provision.sh` (Look for `with CRLF line terminators`)
- **Resolution**:
  ```bash
  # Option A: Convert using sed
  sed -i 's/\r$//' scripts/*.sh tests/*.sh config/*.conf

  # Option B: Convert using dos2unix
  sudo apt-get install -y dos2unix
  dos2unix scripts/*.sh tests/*.sh config/*.conf
  ```

---

## 3. SSH Connection & Authentication Failures

### Symptom: `ssh: connect to host localhost port 22: Connection refused`
- **Root Cause**: OpenSSH daemon is not installed or not running.
- **Diagnostic Commands**:
  ```bash
  # Check if sshd process is active
  sudo systemctl status ssh || sudo service ssh status

  # Check if port 22 is listening
  sudo ss -tuln | grep :22
  ```
- **Resolution**:
  ```bash
  sudo service ssh restart || sudo systemctl restart ssh
  ```

### Symptom: `Permission denied (publickey)`
- **Root Cause**: The server rejected the key due to invalid file permissions or missing key in `authorized_keys`.
- **Diagnostic Procedure**:
  ```bash
  # 1. Verify permissions on target user's .ssh folder (MUST BE 0700)
  ls -ld ~/.ssh
  chmod 700 ~/.ssh

  # 2. Verify permissions on authorized_keys (MUST BE 0600)
  ls -l ~/.ssh/authorized_keys
  chmod 600 ~/.ssh/authorized_keys

  # 3. Check sshd authentication logs for explicit rejection reason
  sudo tail -n 50 /var/log/auth.log
  ```

---

## 4. Docker & Monitoring Stack Issues

### Symptom: `Cannot connect to the Docker daemon at unix:///var/run/docker.sock`
- **Root Cause**: Docker Desktop is not running on Windows, or WSL2 integration is disabled.
- **Resolution**:
  1. Open Docker Desktop in Windows.
  2. Navigate to **Settings -> Resources -> WSL Integration**.
  3. Ensure **Enable integration with my default WSL distro** and **Ubuntu-24.04** are switched ON.
  4. Test in WSL: `docker ps`.

### Symptom: Container Exits Immediately (`Exited (1)`)
- **Diagnostic Commands**:
  ```bash
  # View all containers including stopped ones
  docker compose ps -a

  # Inspect logs of the failing container
  docker compose logs prometheus
  docker compose logs grafana
  ```

### Symptom: Prometheus Target Shows `health: DOWN` (`up == 0`)
- **Root Cause**: Target service is unreachable on the container network, or port is mismatched.
- **Diagnostic Commands**:
  ```bash
  # 1. Query Prometheus targets API
  curl -s http://localhost:9090/api/v1/targets | jq .

  # 2. Test connectivity from inside Prometheus container
  docker exec -it prometheus wget -qO- http://node-exporter:9100/metrics
  ```

### Symptom: Port Conflict (`bind: address already in use: 0.0.0.0:3000` or `9090`)
- **Root Cause**: Another service on the host is already bound to that port.
- **Diagnostic Command**:
  ```bash
  sudo ss -tulpn | grep -E ':(3000|9090|9100|9093)'
  ```
- **Resolution**: Stop the conflicting process with `kill -15 <PID>` or update the published port in `monitoring/docker-compose.yml`.

---

## 5. System Resource Exhaustion (High CPU / Disk Full)

### Symptom: High CPU Load
- **Diagnostic Commands**:
  ```bash
  # Interactive process monitor sorted by CPU
  htop || top -c

  # Top 10 CPU-consuming processes snapshot
  ps aux --sort=-%cpu | head -n 11
  ```

### Symptom: Root Filesystem Full (`No space left on device`)
- **Diagnostic Commands**:
  ```bash
  # Check partition usage
  df -h /

  # Find top 10 largest directories on system
  sudo du -sh /* 2>/dev/null | sort -rh | head -n 10

  # Clean old log files and apt cache
  sudo apt-get clean
  sudo journalctl --vacuum-size=100M
  ```
