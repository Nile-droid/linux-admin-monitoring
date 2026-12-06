# Docker & Containerization Engineering Guide

This guide explains Docker fundamentals, container networking, persistent storage volumes, health checks, and orchestration via Docker Compose.

---

## 1. Containers vs. Virtual Machines

| Feature | Virtual Machine (VM) | Container (Docker) |
| :--- | :--- | :--- |
| **Architecture** | Hypervisor (Type 1 or 2) + Guest OS Kernel | Shared Host Linux Kernel via cgroups & namespaces |
| **Resource Overhead**| Heavy (Gigabytes of RAM, complete virtual OS) | Lightweight (Megabytes, near-native performance) |
| **Startup Time** | Minutes | Milliseconds to Seconds |
| **Isolation** | Hardware-level virtualization | OS-level process & namespace isolation |
| **Portability** | Heavy VM images / disks (.vmdk, .vhd) | OCI compliant lightweight Docker images |

```
+------------------------------------+        +------------------------------------+
|         VIRTUAL MACHINES           |        |             CONTAINERS             |
|------------------------------------|        |------------------------------------|
|  App 1       |  App 2              |        |  App 1       |  App 2              |
|  Libs/Bins   |  Libs/Bins          |        |  Libs/Bins   |  Libs/Bins          |
|  Guest OS 1  |  Guest OS 2         |        |------------------------------------|
|------------------------------------|        |         Docker Engine              |
|          Hypervisor                |        |------------------------------------|
|------------------------------------|        |        Host OS & Kernel            |
|       Physical Hardware            |        |       Physical Hardware            |
+------------------------------------+        +------------------------------------+
```

---

## 2. Docker Core Primitives

1. **Image**: An immutable, read-only template consisting of layered filesystems used to instantiate containers.
2. **Container**: A running, stateful process instance of an image isolated by Linux namespaces (`pid`, `net`, `mnt`, `ipc`, `uts`, `user`) and resource-bounded by `cgroups`.
3. **Volume**: A dedicated storage mechanism outside the container's writable layer managed by Docker to persist data across container restarts.
4. **Network**: A software-defined virtual bridge enabling secure inter-container communication via internal DNS.

---

## 3. Storage Architecture in the Project

The project uses a hybrid storage model:

### A. Named Volumes (Data Persistence)
- **`linux_admin_prometheus_data`**: Persists Prometheus TSDB metric history (`/prometheus`).
- **`linux_admin_grafana_data`**: Persists Grafana user settings, preferences, and session state (`/var/lib/grafana`).
- **`linux_admin_alertmanager_data`**: Persists active alerts and silences (`/alertmanager`).

### B. Read-Only Bind Mounts (Configuration Injection & Host Telemetry)
- **`./prometheus/prometheus.yml:/etc/prometheus/prometheus.yml:ro`**: Injects scrape rules into Prometheus without allowing the container to overwrite host files.
- **`/proc:/host/proc:ro` & `/sys:/host/sys:ro`**: Exposes host kernel telemetry to Node Exporter securely in read-only mode.

---

## 4. Container Networking & Internal DNS

In `monitoring/docker-compose.yml`, all services belong to `linux_admin_monitoring_network`:
- **Bridge Network**: Provides an isolated software bridge.
- **Internal DNS Resolution**: Containers address each other using service names as hostnames:
  - Prometheus connects to Node Exporter via `http://node-exporter:9100/metrics`.
  - Prometheus connects to Alertmanager via `http://alertmanager:9093`.
  - Grafana queries Prometheus via `http://prometheus:9090`.

---

## 5. Docker Container Health Checks

A health check allows Docker to monitor whether an application inside a container is truly operational (not just that the PID is alive).

### Example Configuration:
```yaml
healthcheck:
  test: ["CMD", "wget", "--no-verbose", "--tries=1", "--spider", "http://localhost:9090/-/healthy"]
  interval: 15s
  timeout: 5s
  retries: 3
  start_period: 10s
```

- **`test`**: The command executed inside the container (`--spider` checks HTTP response headers without downloading body).
- **`interval`**: Time between health checks.
- **`timeout`**: Maximum time allowed for check command to finish.
- **`retries`**: Number of consecutive failures required before declaring container `unhealthy`.
- **`start_period`**: Initialization grace period during which failures do not count toward retries.
