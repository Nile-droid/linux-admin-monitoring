# Infrastructure Monitoring, Metrics & Alerting Guide

This guide details the observability architecture, metric collection mechanism, PromQL query syntax, Grafana visualization, and Prometheus alerting rules implemented in this project.

---

## 1. Monitoring Stack Architecture

The observability stack uses a **pull-based** metrics collection model:

```mermaid
flowchart LR
    Host["Linux Kernel / OS"] -->|/proc & /sys| NodeExp["Node Exporter (:9100)"]
    Prom["Prometheus (:9090)"] -->|Pull scrape every 15s| NodeExp
    Prom -->|Pull scrape self| Prom
    Prom -->|Evaluate alerts every 15s| Rules["Alert Rules\n(alerts.yml)"]
    Rules -->|Trigger on threshold breach| AlertMgr["Alertmanager (:9093)"]
    Graf["Grafana (:3000)"] -->|Query PromQL| Prom
```

### Components:
1. **Node Exporter (`prom/node-exporter`)**: Exposes hardware and OS metrics gathered from Linux `/proc` and `/sys` virtual filesystems.
2. **Prometheus (`prom/prometheus`)**: Scrapes HTTP endpoints periodically, indexes metrics with key-value labels, stores them in an efficient time-series database (TSDB), and evaluates alert rules.
3. **Alertmanager (`prom/alertmanager`)**: Receives firing alerts from Prometheus, deduplicates alerts, groups related alerts, and routes them.
4. **Grafana (`grafana/grafana-oss`)**: Queries Prometheus via PromQL and renders dynamic visualization dashboards.

---

## 2. Core Linux Metrics Collected by Node Exporter

| Metric Name | Type | Description |
| :--- | :---: | :--- |
| **`node_cpu_seconds_total`** | Counter | Total seconds CPU spent in each mode (`user`, `system`, `idle`, `iowait`, `irq`). |
| **`node_load1`, `node_load5`, `node_load15`** | Gauge | System load averages over 1, 5, and 15-minute intervals. |
| **`node_memory_MemTotal_bytes`** | Gauge | Total installed physical memory. |
| **`node_memory_MemAvailable_bytes`** | Gauge | Estimated RAM available for starting new applications without swapping. |
| **`node_filesystem_size_bytes`** | Gauge | Total capacity of mounted filesystems in bytes. |
| **`node_filesystem_avail_bytes`** | Gauge | Available filesystem space for unprivileged users. |
| **`node_network_receive_bytes_total`** | Counter | Cumulative bytes received on network interfaces (RX). |
| **`node_network_transmit_bytes_total`** | Counter | Cumulative bytes transmitted on network interfaces (TX). |
| **`up`** | Gauge | Availability status of scrape targets (`1` = reachable, `0` = unreachable). |

---

## 3. PromQL (Prometheus Query Language) Deep-Dive

### A. Real-Time CPU Utilization (%)
```promql
100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[2m])) * 100)
```
- **How it works**:
  1. `rate(node_cpu_seconds_total{mode="idle"}[2m])`: Calculates the per-second rate of idle CPU seconds over the last 2 minutes.
  2. `avg by (instance) (...) * 100`: Averages across all CPU cores and converts to an idle percentage.
  3. `100 - (...)`: Inverts idle percentage to obtain active CPU utilization.

### B. Memory Utilization (%)
```promql
(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100
```
- **How it works**: Computes the proportion of unavailable memory by subtracting available RAM from total RAM.

### C. Root Filesystem Disk Usage (%)
```promql
(1 - (node_filesystem_avail_bytes{mountpoint="/", fstype!="rootfs"} / node_filesystem_size_bytes{mountpoint="/", fstype!="rootfs"})) * 100
```

### D. Linear Predictive Disk Exhaustion (Runout in 4 Hours)
```promql
predict_linear(node_filesystem_avail_bytes{mountpoint="/"}[1h], 4 * 3600) < 0
```
- **How it works**: Performs linear regression over the last 1 hour of available disk space to predict if storage will reach 0 within 4 hours (14,400 seconds).

### E. Network Bandwidth Throughput (Bytes/sec)
```promql
rate(node_network_receive_bytes_total{device!~"lo|docker.*|veth.*"}[1m])
```
- Filters out loopback (`lo`) and container bridge virtual interfaces to capture actual physical/guest traffic.

---

## 4. Alerting Rules Defined in the Project

The rules in `monitoring/prometheus/rules/alerts.yml` implement standard production thresholds:

1. **`HighCPUUsage`**: Triggers when CPU utilization exceeds **85%** continuously for **2 minutes**.
2. **`HighMemoryUsage`**: Triggers when RAM usage exceeds **85%** continuously for **2 minutes**.
3. **`HighDiskUsage`**: Triggers when root filesystem utilization exceeds **80%** continuously for **5 minutes**.
4. **`DiskWillFillIn4Hours`**: Triggers when linear extrapolation predicts storage exhaustion within **4 hours**.
5. **`SystemLoadHigh`**: Triggers when 1-minute load average exceeds **2x available CPU cores** for **3 minutes**.
6. **`NodeExporterDown`**: Triggers when the Node Exporter target is unreachable (`up == 0`) for **1 minute**.

---

## 5. Grafana Dashboard Architecture

The Grafana dashboard is pre-provisioned via configuration files:
- **Datasource definition**: `monitoring/grafana/provisioning/datasources/prometheus.yml` connects to `http://prometheus:9090`.
- **Provider definition**: `monitoring/grafana/provisioning/dashboards/dashboards.yml` monitors `/etc/grafana/provisioning/dashboards/json`.
- **System Dashboard**: `system_dashboard.json` renders:
  - System Uptime, CPU Core Count, Total RAM, Node Exporter State.
  - CPU Usage Breakdown Graph (% user, % system, % iowait).
  - System Load Averages (1m, 5m, 15m).
  - RAM Distribution (Used, Cached/Buffers, Free).
  - Root Filesystem Gauge with visual yellow (75%) and red (85%) threshold markers.
  - Network Throughput (RX/TX Bytes/sec).
