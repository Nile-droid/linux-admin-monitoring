# Linux Administration & DevOps Interview Preparation Guide

This guide provides comprehensive, technically precise answers to 30 core interview questions based on the real architecture, scripts, and observability stack built in this project.

---

### Q1: What is Linux?
**Answer**: Linux is a free, open-source, POSIX-compliant, Unix-like operating system kernel developed by Linus Torvalds. It manages computer hardware resources (CPU, RAM, storage, network interfaces) and provides a secure, multi-user, multi-tasking environment upon which GNU system utilities, libraries, and applications run.

---

### Q2: What is Bash?
**Answer**: Bash (Bourne Again SHell) is an sh-compatible command language interpreter and scripting shell. In DevOps and Linux administration, Bash is used to automate repetitive operational tasks, orchestrate server provisioning, execute health checks, and manage file system operations.

---

### Q3: What is `chmod`?
**Answer**: `chmod` (change mode) is the Linux command used to modify file system access permissions for the owner (`u`), group (`g`), and others (`o`). It accepts octal representation (e.g., `0755`, `0600`, `2775`) or symbolic notation (e.g., `u+rwx`, `g+s`).

---

### Q4: What is `chown`?
**Answer**: `chown` (change owner) is used to change the user and/or group ownership of files and directories. For example, `chown linuxadmin:sysadmins /opt/shared` assigns `linuxadmin` as the owner and `sysadmins` as the owning group.

---

### Q5: What is the difference between a user and a group in Linux?
**Answer**: A **user** represents an individual identity (human account or system service) that executes processes and owns files. A **group** is a logical collection of users that allows administrators to grant common read, write, or execute permissions to multiple users simultaneously without configuring each account individually.

---

### Q6: What is the difference between UID and GID?
**Answer**:
- **UID (User ID)**: A unique integer representing a specific user account (`0` is root; system accounts are `1–999`; human users are `1000+`).
- **GID (Group ID)**: A unique integer representing a group. A user has one **primary GID** (recorded in `/etc/passwd`) and zero or more **supplementary GIDs** (recorded in `/etc/group`).

---

### Q7: What is `sudo` and how does it differ from logging in as root?
**Answer**: `sudo` (SuperUser DO) allows a permitted user to execute specific administrative commands with elevated root privileges. Unlike logging in directly as `root`, `sudo` provides:
1. Granular least-privilege command access via `/etc/sudoers`.
2. Individual accountability and audit logging in `/var/log/auth.log`.
3. Elimination of shared root passwords across team members.

---

### Q8: What is SSH?
**Answer**: Secure Shell (SSH) is an encrypted network protocol operating at the Application Layer (default port 22) that provides secure remote command-line access, terminal emulation, and data communication over insecure networks.

---

### Q9: What is the difference between an SSH client and an SSH server?
**Answer**: An **SSH client** (`ssh`) is the software installed on an administrator's local workstation that initiates an outbound encrypted connection. An **SSH server** (`sshd`) is the daemon running continuously on the remote Linux host listening for incoming connections and authenticating users.

---

### Q10: What is `sshd`?
**Answer**: `sshd` is the OpenSSH server daemon program. It handles key exchanges, authenticates client credentials, creates pseudo-terminals, and launches the user's login shell. Its behavior is configured via `/etc/ssh/sshd_config`.

---

### Q11: Why is port 22 the standard for SSH?
**Answer**: Port 22 was assigned to SSH by the IANA in 1995 when Tatu Ylönen designed SSH to replace insecure protocols like Telnet (port 23) and rlogin (port 513). It is the standard well-known port for SSH traffic.

---

### Q12: How does SSH public/private key authentication work?
**Answer**: SSH key authentication uses asymmetric cryptography:
1. The client generates a key pair: a **Private Key** (kept secret on the client, mode `0600`) and a **Public Key** (placed on the server).
2. During connection, the server generates a random cryptographic challenge string and encrypts it with the client's public key.
3. The client decrypts the challenge using its private key, signs it, and returns the signature to the server.
4. The server verifies the signature using the public key. If verified, access is granted without transmitting passwords or private keys over the network.

---

### Q13: What is `authorized_keys`?
**Answer**: `~/.ssh/authorized_keys` is a file located in a user's home directory that contains the public keys permitted to log into that account via SSH. It must be owned by the user and have strict permissions (`0600`) to prevent unauthorized modification.

---

### Q14: What is Docker?
**Answer**: Docker is an open-source containerization platform that packages applications and their complete runtime dependencies into lightweight, portable containers. Docker leverages Linux kernel features—specifically **namespaces** (for process and network isolation) and **cgroups** (for CPU/memory resource limitation)—to run isolated processes on a shared host kernel.

---

### Q15: What is the difference between a Container and a Virtual Machine?
**Answer**:
- **Virtual Machines**: Virtualize hardware using a Hypervisor. Each VM runs a full guest operating system with its own kernel, consuming gigabytes of RAM and taking minutes to boot.
- **Containers**: Virtualize the operating system. Containers run as isolated processes directly on the host Linux kernel, sharing kernel resources, requiring minimal overhead (megabytes), and starting in seconds.

---

### Q16: What is Docker Compose?
**Answer**: Docker Compose is a declarative tool for defining and orchestrating multi-container Docker applications. Using a YAML file (`docker-compose.yml`), it defines services, networks, volumes, environment variables, dependencies, and health checks, allowing the entire stack to be launched with `docker compose up -d`.

---

### Q17: What is Prometheus?
**Answer**: Prometheus is an open-source systems monitoring and alerting toolkit. It utilizes a **pull-based** time-series data model, scraping metrics over HTTP at configured intervals, storing them indexed by multi-dimensional label key-value pairs, and evaluating alerting rules using PromQL.

---

### Q18: What is Node Exporter?
**Answer**: Node Exporter is an official Prometheus exporter for hardware and OS metrics exposed by *NIX kernels. It reads kernel telemetry from `/proc` and `/sys` filesystems and exposes metrics (CPU, RAM, disk I/O, network traffic, load averages) on `/metrics` (port 9100).

---

### Q19: What is Grafana?
**Answer**: Grafana is an open-source observability and data visualization platform. It connects to datasources like Prometheus, executes queries, and renders real-time interactive graphs, gauges, heatmaps, and stat cards on customizable dashboards.

---

### Q20: What is PromQL?
**Answer**: PromQL (Prometheus Query Language) is the proprietary functional query language for Prometheus. It allows real-time selection, aggregation, and mathematical calculation over time-series data (e.g., `rate()`, `avg()`, `predict_linear()`).

---

### Q21: What is CI (Continuous Integration)?
**Answer**: Continuous Integration is the DevOps engineering practice where developers regularly merge code changes into a central repository, triggering automated pipelines that run linters, static analysis, unit tests, and build checks to detect bugs early.

---

### Q22: What is CD (Continuous Delivery vs. Continuous Deployment)?
**Answer**:
- **Continuous Delivery**: Code changes automatically pass CI and are packaged and tested so they are in a deployable state at all times, with deployment to production triggered manually.
- **Continuous Deployment**: Every change that passes all stages of the automated pipeline is deployed directly into production without manual human approval.

---

### Q23: What is GitHub Actions?
**Answer**: GitHub Actions is a native CI/CD and workflow automation platform integrated directly into GitHub. It executes jobs on virtual runners (e.g., `ubuntu-latest`) based on repository events (`push`, `pull_request`, schedule).

---

### Q24: What is ShellCheck and why is it important in CI?
**Answer**: ShellCheck is a static analysis tool for shell scripts. It detects syntax errors, quoting bugs, subshell pitfalls, command injection vulnerabilities, and non-portable constructs, enforcing production-grade shell scripting quality.

---

### Q25: How do you troubleshoot high CPU utilization on a Linux server?
**Answer**:
1. Run `uptime` or check load averages (1m, 5m, 15m) to see if load is increasing.
2. Run `top -c` or `htop` to identify top CPU-consuming processes and check whether CPU time is spent in `user` mode (application code) or `system` mode (kernel/system calls).
3. Check `iowait` (`%wa`); if high, the CPU is waiting on slow disk I/O. Use `iostat -xz 1 5` to inspect disk latency.
4. If a single rogue process is causing issues: inspect open files with `lsof -p <PID>`, check thread details with `top -H -p <PID>`, and gracefully terminate with `kill -15 <PID>` (or `kill -9 <PID>` as last resort).

---

### Q26: How do you troubleshoot a "Disk Full" condition (`No space left on device`)?
**Answer**:
1. Run `df -h /` to confirm the full partition.
2. Check inode exhaustion with `df -i /` (a disk can be out of inodes even if disk space is available, caused by millions of tiny files).
3. Find the largest directories: `sudo du -sh /* 2>/dev/null | sort -rh | head -n 10`.
4. Check for unlinked open files held by running processes: `sudo lsof +L1` (if a large log file was deleted with `rm` while a process still held an open file descriptor, the space is not freed until the process is restarted).
5. Rotate or vacuum logs: `sudo journalctl --vacuum-size=100M` and clear apt cache `sudo apt-get clean`.

---

### Q27: How do you troubleshoot an SSH connection failure?
**Answer**:
1. Test connectivity and port state: `nc -zv <host> 22` or `sudo ss -tuln | grep :22`.
2. Inspect SSH service status on server: `sudo systemctl status ssh`.
3. Check client debug output with verbose flags: `ssh -vvv user@host`.
4. Verify file permissions: `chmod 700 ~/.ssh` and `chmod 600 ~/.ssh/authorized_keys`.
5. Check server authentication audit logs: `sudo tail -f /var/log/auth.log`.

---

### Q28: How does the monitoring stack in your project work end-to-end?
**Answer**:
1. Node Exporter runs as a container with read-only host mounts (`/proc`, `/sys`, `/rootfs`) and collects Linux kernel telemetry.
2. Prometheus pulls metrics from Node Exporter (`:9100/metrics`) every 15 seconds over an isolated Docker bridge network.
3. Prometheus evaluates alerting rules in `alerts.yml`. If CPU exceeds 85% or disk exceeds 80%, alerts are dispatched to Alertmanager (`:9093`).
4. Grafana queries Prometheus via PromQL and displays metrics on a dashboard.

---

### Q29: How does your provisioning script avoid creating duplicate users or failing on rerun (Idempotency)?
**Answer**:
Before executing any state-changing commands:
1. It queries system databases using `getent group <group>` and `id -u <user>`.
2. If the user or group already exists, the script logs the existing state and updates supplementary groups using `usermod -aG` instead of calling `useradd`.
3. For directories, it uses `mkdir -p` and checks current ownership with `stat -c '%U:%G'` before invoking `chown` or `chmod`.

---

### Q30: What architectural changes would you make when moving this project to a production cloud environment (AWS EC2 / Bare Metal)?
**Answer**:
1. **Centralized Secret Management**: Replace local key configs with HashiCorp Vault or AWS Secrets Manager.
2. **Persistent Remote Storage**: Use Prometheus Remote Write with Amazon Managed Prometheus, Thanos, or Cortex for long-term historical metrics across multiple nodes.
3. **Log Aggregation**: Integrate Promtail + Grafana Loki or Elasticsearch/Fluentd for centralized log indexing.
4. **Configuration Management**: Refactor provisioning scripts into modular Ansible playbooks or Terraform infrastructure-as-code modules.
5. **Security**: Enforce strict firewall rules (Security Groups), disable password authentication completely, bind monitoring web UIs behind an HTTPS reverse proxy (Nginx/Traefik) with OAuth2 / SSO authentication.
