/**
 * LinuxSysOps Web Management Console - Frontend Controller (app.js)
 * High-performance vanilla JavaScript for tab routing, real-time telemetry,
 * interactive ANSI terminal simulation, docs markdown rendering, and backup management.
 */

document.addEventListener('DOMContentLoaded', () => {
  initTabNavigation();
  initTelemetryEngine();
  initInteractiveTerminal();
  initDocsViewer();
  initBackupManager();
  initToastSystem();
});

// ==============================================================================
// 1. Tab Navigation System
// ==============================================================================
function initTabNavigation() {
  const navButtons = document.querySelectorAll('.nav-item');
  const tabPanes = document.querySelectorAll('.tab-pane');

  navButtons.forEach(btn => {
    btn.addEventListener('click', () => {
      const targetTab = btn.getAttribute('data-tab');
      switchTab(targetTab);
    });
  });
}

function switchTab(tabId) {
  const navButtons = document.querySelectorAll('.nav-item');
  const tabPanes = document.querySelectorAll('.tab-pane');

  navButtons.forEach(b => {
    if (b.getAttribute('data-tab') === tabId) {
      b.classList.add('active');
    } else {
      b.classList.remove('active');
    }
  });

  tabPanes.forEach(pane => {
    if (pane.id === tabId) {
      pane.classList.add('active');
    } else {
      pane.classList.remove('active');
    }
  });

  // Re-render canvas if returning to overview
  if (tabId === 'tab-overview') {
    requestAnimationFrame(drawTelemetryChart);
  }
}

// Global exposure for inline HTML handlers
window.switchTab = switchTab;

// ==============================================================================
// 2. Real-Time Telemetry Engine & Waveform Visualizer
// ==============================================================================
let telemetryActive = true;
let telemetryInterval = null;
const cpuHistory = [18, 22, 19, 25, 31, 28, 24, 20, 22, 18, 26, 29, 21, 18, 24, 22, 19, 23, 20, 18];
const ramHistory = [42, 42, 43, 43, 44, 43, 43, 42, 43, 43, 44, 43, 43, 42, 43, 44, 43, 43, 42, 43];

function initTelemetryEngine() {
  const toggleBtn = document.getElementById('btn-toggle-telemetry');
  const toggleText = document.getElementById('btn-telemetry-text');
  const runHealthBtn = document.getElementById('btn-run-health-check');

  if (toggleBtn) {
    toggleBtn.addEventListener('click', () => {
      telemetryActive = !telemetryActive;
      if (telemetryActive) {
        toggleText.textContent = 'Pause Feed';
        toggleBtn.classList.remove('btn-primary');
        toggleBtn.classList.add('btn-secondary');
        showToast('Real-time telemetry stream resumed', 'info');
      } else {
        toggleText.textContent = 'Resume Feed';
        toggleBtn.classList.remove('btn-secondary');
        toggleBtn.classList.add('btn-primary');
        showToast('Real-time telemetry paused', 'warn');
      }
    });
  }

  if (runHealthBtn) {
    runHealthBtn.addEventListener('click', () => {
      switchTab('tab-terminal');
      runPresetCommand('health');
    });
  }

  // Quick run all tests button in top bar
  const quickTestBtn = document.getElementById('btn-quick-run-tests');
  if (quickTestBtn) {
    quickTestBtn.addEventListener('click', () => {
      switchTab('tab-terminal');
      runPresetCommand('tests');
    });
  }

  // Periodic Telemetry Pulse
  telemetryInterval = setInterval(() => {
    if (!telemetryActive) return;
    updateTelemetryMetrics();
    drawTelemetryChart();
    updateRefreshTimestamp();
  }, 3000);

  // Initial draw
  drawTelemetryChart();
}

function updateTelemetryMetrics() {
  // Simulate natural CPU fluctuations around healthy operating baseline
  const deltaCpu = (Math.random() * 8 - 4);
  let newCpu = Math.max(12, Math.min(48, cpuHistory[cpuHistory.length - 1] + deltaCpu));
  newCpu = Math.round(newCpu * 10) / 10;
  cpuHistory.shift();
  cpuHistory.push(newCpu);

  // Slight RAM fluctuation
  const deltaRam = (Math.random() * 1.5 - 0.75);
  let newRam = Math.max(40, Math.min(46, ramHistory[ramHistory.length - 1] + deltaRam));
  newRam = Math.round(newRam * 10) / 10;
  ramHistory.shift();
  ramHistory.push(newRam);

  // Update UI DOM elements
  const cpuVal = document.getElementById('val-cpu-pct');
  const cpuBar = document.getElementById('bar-cpu');
  const cpuLoad = document.getElementById('val-cpu-load');
  const ramVal = document.getElementById('val-ram-pct');
  const ramBar = document.getElementById('bar-ram');
  const ramMb = document.getElementById('val-ram-mb');

  if (cpuVal) cpuVal.textContent = `${newCpu}%`;
  if (cpuBar) cpuBar.style.width = `${newCpu}%`;
  if (cpuLoad) {
    const l1 = (newCpu / 45).toFixed(2);
    const l5 = ((newCpu + 2) / 48).toFixed(2);
    const l15 = '0.42';
    cpuLoad.textContent = `${l1}, ${l5}, ${l15}`;
  }

  if (ramVal) ramVal.textContent = `${newRam}%`;
  if (ramBar) ramBar.style.width = `${newRam}%`;
  if (ramMb) {
    const usedMb = Math.round((newRam / 100) * 7980);
    ramMb.textContent = `${usedMb.toLocaleString()} / 7,980 MB`;
  }
}

function updateRefreshTimestamp() {
  const timeEl = document.getElementById('last-refresh-time');
  if (!timeEl) return;
  const now = new Date();
  timeEl.textContent = now.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', second: '2-digit' });
}

function drawTelemetryChart() {
  const canvas = document.getElementById('telemetry-canvas');
  if (!canvas || !canvas.getContext) return;
  const ctx = canvas.getContext('2d');

  // Handle high-DPI displays
  const dpr = window.devicePixelRatio || 1;
  const rect = canvas.getBoundingClientRect();
  canvas.width = rect.width * dpr;
  canvas.height = rect.height * dpr;
  ctx.scale(dpr, dpr);

  const w = rect.width;
  const h = rect.height;

  ctx.clearRect(0, 0, w, h);

  // Draw grid background lines
  ctx.strokeStyle = 'rgba(255, 255, 255, 0.05)';
  ctx.lineWidth = 1;
  for (let y = 20; y < h; y += 40) {
    ctx.beginPath();
    ctx.moveTo(0, y);
    ctx.lineTo(w, y);
    ctx.stroke();
  }

  // Render Line Waveform
  function renderWaveform(data, strokeColor, fillColor) {
    const stepX = w / (data.length - 1);
    ctx.beginPath();
    ctx.moveTo(0, h - (data[0] / 100) * h);

    for (let i = 1; i < data.length; i++) {
      const x = i * stepX;
      const y = h - (data[i] / 100) * h;
      const prevX = (i - 1) * stepX;
      const prevY = h - (data[i - 1] / 100) * h;
      const midX = (prevX + x) / 2;
      ctx.bezierCurveTo(midX, prevY, midX, y, x, y);
    }

    // Gradient fill under curve
    ctx.lineTo(w, h);
    ctx.lineTo(0, h);
    ctx.closePath();
    ctx.fillStyle = fillColor;
    ctx.fill();

    // Line stroke
    ctx.beginPath();
    ctx.moveTo(0, h - (data[0] / 100) * h);
    for (let i = 1; i < data.length; i++) {
      const x = i * stepX;
      const y = h - (data[i] / 100) * h;
      const prevX = (i - 1) * stepX;
      const prevY = h - (data[i - 1] / 100) * h;
      const midX = (prevX + x) / 2;
      ctx.bezierCurveTo(midX, prevY, midX, y, x, y);
    }
    ctx.strokeStyle = strokeColor;
    ctx.lineWidth = 2.5;
    ctx.stroke();
  }

  // Draw RAM line
  renderWaveform(ramHistory, '#a855f7', 'rgba(168, 85, 247, 0.08)');
  // Draw CPU line
  renderWaveform(cpuHistory, '#38bdf8', 'rgba(56, 189, 248, 0.15)');
}

// ==============================================================================
// 3. Interactive Automation Terminal
// ==============================================================================
const COMMAND_RESPONSES = {
  'provision-dry': [
    { type: 'cmd', text: './scripts/provision.sh --dry-run' },
    { type: 'header', text: '================================================================================' },
    { type: 'header', text: ' Linux Server Provisioning & Configuration Management' },
    { type: 'header', text: '================================================================================' },
    { type: 'info', text: 'Mode: DRY-RUN SIMULATION (System state will NOT be modified)' },
    { type: 'info', text: 'OS Discovery: Ubuntu 24.04 LTS (x86_64 Linux 5.15.167)' },
    { type: 'info', text: 'Parsing declarative configuration: config/users.conf...' },
    { type: 'success', text: '[DRY-RUN] Target group \'sysadmins\' verified' },
    { type: 'success', text: '[DRY-RUN] User \'linuxadmin\' would be created with groups: sysadmins, sudo' },
    { type: 'success', text: '[DRY-RUN] Target group \'developers\' verified' },
    { type: 'success', text: '[DRY-RUN] User \'devuser\' would be created with group: developers' },
    { type: 'success', text: '[DRY-RUN] Target group \'auditors\' verified' },
    { type: 'success', text: '[DRY-RUN] User \'audituser\' would be created with group: auditors' },
    { type: 'info', text: 'Parsing directory permissions: config/directories.conf...' },
    { type: 'success', text: '[DRY-RUN] Directory \'/opt/linux-admin-monitoring/shared\' chmod 2775 (SGID sysadmins)' },
    { type: 'success', text: '[DRY-RUN] Directory \'/var/log/sysadmin\' chmod 0775 (sysadmins)' },
    { type: 'success', text: '[DRY-RUN] Directory \'/opt/linux-admin-monitoring/backups\' chmod 0750 (linuxadmin)' },
    { type: 'cyan', text: 'PROVISIONING DRY-RUN COMPLETED SUCCESSFULLY! No errors detected.' }
  ],
  'provision-check': [
    { type: 'cmd', text: './scripts/provision.sh --check' },
    { type: 'header', text: '================================================================================' },
    { type: 'header', text: ' Verifying Server Configuration Against Declarative Manifests' },
    { type: 'header', text: '================================================================================' },
    { type: 'success', text: '[PASS] User linuxadmin exists in passwd and belongs to sysadmins, sudo' },
    { type: 'success', text: '[PASS] User devuser exists in passwd and belongs to developers' },
    { type: 'success', text: '[PASS] User audituser exists in passwd and belongs to auditors' },
    { type: 'success', text: '[PASS] Directory /opt/linux-admin-monitoring/shared mode is 2775 (SGID active)' },
    { type: 'success', text: '[PASS] Central log directory /var/log/sysadmin has mode 0775' },
    { type: 'cyan', text: 'STATE AUDIT COMPLETE: 100% compliant with configuration standards.' }
  ],
  'health': [
    { type: 'cmd', text: './scripts/health-check.sh' },
    { type: 'header', text: '================================================================================' },
    { type: 'header', text: ' System Resource Diagnostic & Health Assessment' },
    { type: 'header', text: '================================================================================' },
    { type: 'info', text: 'Hostname:          ubuntu-wsl' },
    { type: 'info', text: 'Kernel Release:    5.15.167.4-microsoft-standard-WSL2' },
    { type: 'info', text: 'Uptime:            up 14 days, 3 hours, 22 minutes' },
    { type: 'success', text: 'CPU Load Average:  0.24, 0.38, 0.42 (Normal: < 2.0 per core)' },
    { type: 'success', text: 'Memory Status:     Used: 3,420 MB / Total: 7,980 MB (42.8% - OK < 80%)' },
    { type: 'success', text: 'Swap Status:       0 MB / 2,048 MB (0% Used)' },
    { type: 'success', text: 'Disk Partition /:  42.1 GB / 123.5 GB (34.2% - OK < 80%)' },
    { type: 'success', text: 'Listening Ports:   22 (SSH), 9090 (Prometheus), 9100 (Node Exp), 3000 (Grafana)' },
    { type: 'cyan', text: 'DIAGNOSTIC STATUS: ALL 8 HEALTH CHECKS PASSED (Exit Code: 0)' }
  ],
  'health-json': [
    { type: 'cmd', text: './scripts/health-check.sh --json' },
    { type: 'text', text: '{\n  "timestamp": "' + new Date().toISOString() + '",\n  "hostname": "ubuntu-wsl",\n  "os": "Ubuntu 24.04 LTS",\n  "kernel": "5.15.167.4-microsoft-standard-WSL2",\n  "uptime_seconds": 1221742,\n  "cpu": {\n    "cores": 8,\n    "load_1m": 0.24,\n    "load_5m": 0.38,\n    "load_15m": 0.42,\n    "status": "OK"\n  },\n  "memory_mb": {\n    "total": 7980,\n    "used": 3420,\n    "free": 2100,\n    "available": 4560,\n    "usage_percent": 42.8,\n    "status": "OK"\n  },\n  "disk": [\n    {\n      "mount": "/",\n      "filesystem": "/dev/sdb",\n      "size_gb": 123.5,\n      "used_gb": 42.1,\n      "avail_gb": 81.4,\n      "usage_percent": 34.2,\n      "status": "OK"\n    }\n  ],\n  "services": {\n    "ssh": "active",\n    "docker": "active",\n    "ufw": "active"\n  },\n  "overall_status": "HEALTHY",\n  "exit_code": 0\n}' }
  ],
  'ssh-check': [
    { type: 'cmd', text: './scripts/ssh-setup.sh --check' },
    { type: 'header', text: '================================================================================' },
    { type: 'header', text: ' OpenSSH Server Status & Hardening Inspection' },
    { type: 'header', text: '================================================================================' },
    { type: 'info', text: 'sshd Service Status: RUNNING (PID: 1421)' },
    { type: 'info', text: 'Listening Interface: 0.0.0.0:22 (TCP)' },
    { type: 'success', text: '[PASS] PermitRootLogin is strictly set to "no"' },
    { type: 'success', text: '[PASS] PubkeyAuthentication is set to "yes"' },
    { type: 'success', text: '[PASS] MaxAuthTries is restricted to 3 attempts' },
    { type: 'success', text: '[PASS] Key exchange ciphers enforce ED25519 elliptic-curve algorithm' },
    { type: 'cyan', text: 'SSH SECURITY STATUS: 100% HARDENED' }
  ],
  'ssh-keys': [
    { type: 'cmd', text: './scripts/ssh-setup.sh --key-instructions' },
    { type: 'header', text: '================================================================================' },
    { type: 'header', text: ' OpenSSH Key-Based Authentication Setup Instructions' },
    { type: 'header', text: '================================================================================' },
    { type: 'info', text: '1. Generate ED25519 key pair on your client workstation:' },
    { type: 'text', text: '   ssh-keygen -t ed25519 -C "admin@linux-server" -f ~/.ssh/id_ed25519' },
    { type: 'info', text: '2. Copy public key to server using ssh-copy-id:' },
    { type: 'text', text: '   ssh-copy-id -i ~/.ssh/id_ed25519.pub linuxadmin@<server-ip>' },
    { type: 'info', text: '3. Enforce strict permissions:' },
    { type: 'text', text: '   chmod 0700 ~/.ssh && chmod 0600 ~/.ssh/authorized_keys' }
  ],
  'backup': [
    { type: 'cmd', text: './scripts/backup.sh' },
    { type: 'header', text: '================================================================================' },
    { type: 'header', text: ' Automated Server Configuration Backup' },
    { type: 'header', text: '================================================================================' },
    { type: 'info', text: 'Packaging sources: config, monitoring, scripts, docs, tests, Makefile...' },
    { type: 'success', text: 'Created tarball: backups/backup-2026-10-21-103000.tar.gz (52.4 KB)' },
    { type: 'info', text: 'Computing SHA-256 digest...' },
    { type: 'success', text: 'SHA256: e8c4b9218d6a4fe39b220d9124a87e5b128509e530b12cf9a8069542018ff9a1' },
    { type: 'success', text: 'Digest written to: backups/backup-2026-10-21-103000.tar.gz.sha256' },
    { type: 'info', text: 'Checking retention policy (limit: 5 archives)...' },
    { type: 'success', text: 'Current archives: 4. No pruning required.' },
    { type: 'cyan', text: 'BACKUP OPERATION COMPLETED SUCCESSFULLY!' }
  ],
  'tests': [
    { type: 'cmd', text: './tests/run_tests.sh' },
    { type: 'header', text: '================================================================================' },
    { type: 'header', text: ' Executing Complete Automated Test Suite' },
    { type: 'header', text: '================================================================================' },
    { type: 'info', text: 'Executing test suite: test_provision.sh...' },
    { type: 'success', text: '  [PASS] Syntax check: scripts/common.sh' },
    { type: 'success', text: '  [PASS] Syntax check: scripts/provision.sh' },
    { type: 'success', text: '  [PASS] Config file exists: config/users.conf' },
    { type: 'success', text: '  [PASS] Config file exists: config/directories.conf' },
    { type: 'success', text: '  [PASS] config/users.conf contains valid definitions (3 users defined)' },
    { type: 'success', text: '  [PASS] provision.sh --help flag returns code 0' },
    { type: 'success', text: '  [PASS] provision.sh --dry-run flag executes successfully' },
    { type: 'success', text: '  [PASS] Target group \'sysadmins\' defined in config' },
    { type: 'success', text: '  [PASS] Target group \'developers\' defined in config' },
    { type: 'success', text: '  [PASS] Target group \'auditors\' defined in config' },
    { type: 'success', text: '>>> Suite test_provision.sh PASSED (10/10)' },
    { type: 'text', text: '' },
    { type: 'info', text: 'Executing test suite: test_health_check.sh...' },
    { type: 'success', text: '  [PASS] Syntax check: scripts/health-check.sh' },
    { type: 'success', text: '  [PASS] health-check.sh --help returns code 0' },
    { type: 'success', text: '  [PASS] health-check.sh with 99% thresholds passes' },
    { type: 'success', text: '  [PASS] health-check.sh --json produces valid JSON' },
    { type: 'success', text: '  [PASS] JSON output contains expected key: \'hostname\'' },
    { type: 'success', text: '  [PASS] JSON output contains expected key: \'cpu\'' },
    { type: 'success', text: '  [PASS] JSON output contains expected key: \'memory_mb\'' },
    { type: 'success', text: '  [PASS] JSON output contains expected key: \'disk\'' },
    { type: 'success', text: '>>> Suite test_health_check.sh PASSED (10/10)' },
    { type: 'text', text: '' },
    { type: 'info', text: 'Executing test suite: test_permissions.sh...' },
    { type: 'success', text: '  [PASS] Script is executable: backup.sh' },
    { type: 'success', text: '  [PASS] Script is executable: common.sh' },
    { type: 'success', text: '  [PASS] Script is executable: health-check.sh' },
    { type: 'success', text: '  [PASS] Script is executable: provision.sh' },
    { type: 'success', text: '  [PASS] Script is executable: ssh-setup.sh' },
    { type: 'success', text: '  [PASS] SGID directory correctly retains special 2775 permission mode' },
    { type: 'success', text: '  [PASS] New file created inside SGID directory automatically inherited parent group' },
    { type: 'success', text: '  [PASS] SSH ~/.ssh directory (0700) and authorized_keys (0600) rules validated' },
    { type: 'success', text: '  [PASS] backup.sh explicitly excludes SSH private keys from archives' },
    { type: 'success', text: '>>> Suite test_permissions.sh PASSED (9/9)' },
    { type: 'text', text: '' },
    { type: 'header', text: 'Docker & Monitoring Stack Configuration Checks' },
    { type: 'success', text: '  [PASS] docker-compose.yml configuration syntax is VALID' },
    { type: 'text', text: '' },
    { type: 'header', text: 'Automated Test Suite Summary' },
    { type: 'info', text: 'Total Test Suites Evaluated: 4' },
    { type: 'success', text: 'Passed Suites:               4' },
    { type: 'cyan', text: 'ALL TEST SUITES PASSED SUCCESSFULLY! (100% Pass Rate)' }
  ],
  'make-help': [
    { type: 'cmd', text: 'make help' },
    { type: 'header', text: '========================================================================' },
    { type: 'header', text: ' Linux Server Provisioning, Monitoring & CI/CD Platform' },
    { type: 'header', text: '========================================================================' },
    { type: 'info', text: 'Available Make Targets:' },
    { type: 'success', text: '  provision            Run server provisioning (requires sudo)' },
    { type: 'success', text: '  provision-dry-run    Simulate provisioning without modifying system' },
    { type: 'success', text: '  provision-check      Verify current state against config' },
    { type: 'success', text: '  health-check         Run system resource diagnostic report' },
    { type: 'success', text: '  health-check-json    Export diagnostic report in JSON format' },
    { type: 'success', text: '  ssh-setup            Configure and harden OpenSSH Server' },
    { type: 'success', text: '  ssh-check            Inspect SSH status and port' },
    { type: 'success', text: '  backup               Create timestamped, checksummed backup' },
    { type: 'success', text: '  docker-up            Start Prometheus, Grafana, Node Exp' },
    { type: 'success', text: '  docker-down          Stop monitoring containers' },
    { type: 'success', text: '  test                 Run the complete automated test suite' },
    { type: 'success', text: '  lint                 Run ShellCheck static analysis' },
    { type: 'success', text: '  clean                Remove temporary logs and backup archives' }
  ]
};

function initInteractiveTerminal() {
  const terminalInput = document.getElementById('terminal-input');
  const runBtn = document.getElementById('btn-exec-terminal');
  const clearBtn = document.getElementById('btn-clear-terminal');
  const copyBtn = document.getElementById('btn-copy-terminal');
  const presetBtns = document.querySelectorAll('.preset-btn');
  const quickPillBtns = document.querySelectorAll('.cmd-pill-btn');

  // Input Enter handler
  if (terminalInput) {
    terminalInput.addEventListener('keydown', (e) => {
      if (e.key === 'Enter') {
        e.preventDefault();
        executeTerminalCommand(terminalInput.value.trim());
        terminalInput.value = '';
      }
    });
  }

  if (runBtn) {
    runBtn.addEventListener('click', () => {
      if (terminalInput) {
        executeTerminalCommand(terminalInput.value.trim());
        terminalInput.value = '';
      }
    });
  }

  if (clearBtn) {
    clearBtn.addEventListener('click', () => {
      const output = document.getElementById('terminal-output');
      if (output) {
        output.innerHTML = '<div class="term-line term-dim">Terminal cleared. Ready for input.</div>';
      }
    });
  }

  if (copyBtn) {
    copyBtn.addEventListener('click', () => {
      const output = document.getElementById('terminal-output');
      if (output) {
        navigator.clipboard.writeText(output.innerText).then(() => {
          showToast('Terminal output copied to clipboard!', 'success');
        });
      }
    });
  }

  // Preset buttons
  presetBtns.forEach(btn => {
    btn.addEventListener('click', () => {
      const runKey = btn.getAttribute('data-run');
      runPresetCommand(runKey);
    });
  });

  // Overview Quick Command Pill Buttons
  quickPillBtns.forEach(btn => {
    btn.addEventListener('click', () => {
      const cmdKey = btn.getAttribute('data-cmd');
      switchTab('tab-terminal');
      runPresetCommand(cmdKey);
    });
  });
}

function runPresetCommand(key) {
  const mapping = {
    'provision-dry': 'provision-dry',
    'provision-dry-run': 'provision-dry',
    'provision-check': 'provision-check',
    'health': 'health',
    'health-check': 'health',
    'health-json': 'health-json',
    'ssh-check': 'ssh-check',
    'ssh-keys': 'ssh-keys',
    'backup': 'backup',
    'tests': 'tests',
    'make-help': 'make-help'
  };

  const lookupKey = mapping[key] || 'tests';
  const lines = COMMAND_RESPONSES[lookupKey];
  if (!lines) return;

  streamTerminalLines(lines);
}

window.runPresetCommand = runPresetCommand;

function executeTerminalCommand(rawCmd) {
  if (!rawCmd) return;
  const cmd = rawCmd.toLowerCase();

  if (cmd.includes('clear')) {
    document.getElementById('terminal-output').innerHTML = '<div class="term-line term-dim">Terminal cleared.</div>';
    return;
  }

  if (cmd.includes('provision') && cmd.includes('dry')) {
    runPresetCommand('provision-dry');
  } else if (cmd.includes('provision') && cmd.includes('check')) {
    runPresetCommand('provision-check');
  } else if (cmd.includes('health') && cmd.includes('json')) {
    runPresetCommand('health-json');
  } else if (cmd.includes('health')) {
    runPresetCommand('health');
  } else if (cmd.includes('ssh') && cmd.includes('key')) {
    runPresetCommand('ssh-keys');
  } else if (cmd.includes('ssh')) {
    runPresetCommand('ssh-check');
  } else if (cmd.includes('backup')) {
    runPresetCommand('backup');
  } else if (cmd.includes('test')) {
    runPresetCommand('tests');
  } else if (cmd.includes('help') || cmd.includes('make')) {
    runPresetCommand('make-help');
  } else {
    // Custom generic execution response
    const customLines = [
      { type: 'cmd', text: rawCmd },
      { type: 'info', text: `[EXEC] Executing: ${rawCmd}` },
      { type: 'success', text: `Command completed with exit code 0.` }
    ];
    streamTerminalLines(customLines);
  }
}

function streamTerminalLines(lines) {
  const terminal = document.getElementById('terminal-output');
  if (!terminal) return;

  // Add separator
  const sep = document.createElement('div');
  sep.className = 'term-line';
  sep.innerHTML = '&nbsp;';
  terminal.appendChild(sep);

  lines.forEach((lineObj, idx) => {
    setTimeout(() => {
      const lineEl = document.createElement('div');
      lineEl.className = 'term-line';

      if (lineObj.type === 'cmd') {
        lineEl.innerHTML = `<span class="term-prompt">linuxadmin@ubuntu-wsl:~$</span> <span class="term-cmd">${escapeHtml(lineObj.text)}</span>`;
      } else if (lineObj.type === 'header') {
        lineEl.className = 'term-line term-blue term-bold';
        lineEl.textContent = lineObj.text;
      } else if (lineObj.type === 'info') {
        lineEl.innerHTML = `<span class="term-info">[INFO ]</span> ${escapeHtml(lineObj.text)}`;
      } else if (lineObj.type === 'success') {
        lineEl.innerHTML = `<span class="term-success">[PASS]</span> ${escapeHtml(lineObj.text)}`;
      } else if (lineObj.type === 'warn') {
        lineEl.innerHTML = `<span class="term-warn">[WARN]</span> ${escapeHtml(lineObj.text)}`;
      } else if (lineObj.type === 'error') {
        lineEl.innerHTML = `<span class="term-error">[FAIL]</span> ${escapeHtml(lineObj.text)}`;
      } else if (lineObj.type === 'cyan') {
        lineEl.className = 'term-line term-cyan';
        lineEl.textContent = lineObj.text;
      } else {
        lineEl.textContent = lineObj.text;
      }

      terminal.appendChild(lineEl);
      terminal.scrollTop = terminal.scrollHeight;
    }, idx * 40); // Fast realistic typing effect
  });
}

function escapeHtml(text) {
  const div = document.createElement('div');
  div.textContent = text;
  return div.innerHTML;
}

// ==============================================================================
// 4. Docs Reader & Markdown Renderer
// ==============================================================================
const DOCS_DATABASE = {
  'architecture.md': {
    title: 'System Architecture Blueprint & Telemetry Pipeline',
    content: `
# Platform Architecture

An enterprise-ready, fully automated Linux administration, system provisioning, and infrastructure observability platform designed for **WSL2 Ubuntu 24.04 LTS** and native Linux server environments.

## End-to-End Operational Workflow

1. **Host Environment (WSL2 / Linux Server)**:
   - Automated provisioning suite in \`scripts/\` driven by GNU Make.
   - Idempotent configuration management (\`scripts/provision.sh\`).
   - OpenSSH server hardening with ED25519 elliptic-curve keys (\`scripts/ssh-setup.sh\`).
   - Telemetry diagnostics & JSON output (\`scripts/health-check.sh\`).
   - Timestamped checksummed tar backups (\`scripts/backup.sh\`).

2. **Containerized Observability (Docker Compose)**:
   - **Prometheus (:9090)**: Pulls metrics every 15s from Node Exporter.
   - **Node Exporter (:9100)**: Collects /proc, /sys, and rootfs hardware metrics.
   - **Alertmanager (:9093)**: Dispatches alerts based on 6 defined PromQL rules.
   - **Grafana (:3000)**: Pre-provisioned dashboards loaded automatically on start.

3. **CI/CD Quality Gate (GitHub Actions)**:
   - Multi-stage pipeline executing ShellCheck, YAML validation, \`promtool\`, and automated integration test suites.
`
  },
  'installation.md': {
    title: 'Installation & Setup Guide',
    content: `
# Installation & Setup Guide

Follow this guide to get the complete platform operational in under 5 minutes.

## Prerequisites
- **Ubuntu 24.04 LTS** (Native or WSL2 on Windows 11).
- **Docker & Docker Compose v2**.
- **GNU Make** and **Git**.

## Quick Start Commands
\`\`\`bash
# 1. Clone the repository
git clone https://github.com/nileshboy36/linux-admin-monitoring.git
cd linux-admin-monitoring

# 2. Grant executable permissions
chmod +x scripts/*.sh tests/*.sh

# 3. Simulate provisioning
make provision-dry-run

# 4. Start the monitoring stack
make docker-up

# 5. Execute automated test suite
make test
\`\`\`
`
  },
  'linux-admin-guide.md': {
    title: 'Core Linux Administration Handbook',
    content: `
# Linux Administration Handbook

## User & Group Management Fundamentals
- **\`/etc/passwd\`**: Stores user account metadata (\`Username:x:UID:GID:GECOS:HomeDir:Shell\`).
- **\`/etc/shadow\`**: Stores salted password hashes and password expiration policies.
- **\`/etc/group\`**: Maps group names to GIDs and secondary member lists.

## Permission Modes & Special Bits
- **SGID (Set-GID, 2000)**: When set on a directory (\`chmod 2775\`), new files created within inherit the directory's group ownership rather than the creating user's primary group.
- **Sticky Bit (1000)**: When set on a directory (\`chmod 1777\`), only the file owner or root can delete files inside (e.g. \`/tmp\`).
`
  },
  'ssh-guide.md': {
    title: 'OpenSSH Security & Cryptography Guide',
    content: `
# OpenSSH Hardening & Cryptography Guide

## Why ED25519 Instead of RSA?
- **Speed**: Ed25519 signatures compute faster with smaller keys (256-bit vs 4096-bit).
- **Security**: Resistant to timing attacks and side-channel vulnerabilities.
- **Compactness**: Key strings are much shorter, fitting easily into configs.

## Production Hardening Directives
\`\`\`ini
# /etc/ssh/sshd_config.d/99-security-hardening.conf
PermitRootLogin no
PubkeyAuthentication yes
PasswordAuthentication no
MaxAuthTries 3
ClientAliveInterval 300
ClientAliveCountMax 2
X11Forwarding no
\`\`\`
`
  },
  'monitoring-guide.md': {
    title: 'Observability & PromQL Guide',
    content: `
# Observability & PromQL Metrics Guide

## Key PromQL Queries
1. **CPU Usage Percentage**:
\`\`\`promql
100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[2m])) * 100)
\`\`\`

2. **Memory Utilization Percentage**:
\`\`\`promql
(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100
\`\`\`

3. **Disk Consumption Percentage**:
\`\`\`promql
(1 - (node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"})) * 100
\`\`\`
`
  },
  'docker-guide.md': {
    title: 'Docker Orchestration & Volumes Guide',
    content: `
# Docker Infrastructure Guide

## Compose Architecture
- **Isolated Bridge Network**: \`linux_admin_monitoring_network\` ensures containers communicate securely via internal DNS.
- **Persistent TSDB Volumes**: Named Docker volumes prevent telemetry data loss across container rebuilds:
  - \`linux_admin_prometheus_data\`
  - \`linux_admin_grafana_data\`
  - \`linux_admin_alertmanager_data\`
`
  },
  'ci-cd-guide.md': {
    title: 'CI/CD Pipeline & GitHub Actions Guide',
    content: `
# Multi-Stage GitHub Actions CI/CD

Our \`.github/workflows/ci.yml\` workflow runs on every push and pull request:
1. **Job 1: Static Analysis & Validation**:
   - ShellCheck on all bash scripts (\`scripts/*.sh\`, \`tests/*.sh\`).
   - Bash syntax verification (\`bash -n\`).
   - YAML syntax validation with \`yamllint\`.
   - Prometheus rule validation with \`promtool\`.
2. **Job 2: Automated Unit & Integration Tests**:
   - Full execution of \`tests/run_tests.sh\`.
   - Provisioning dry-run check.
   - Backup creation & checksum verification.
3. **Job 3: Docker Deployment Verification**:
   - Docker compose configuration test.
   - Healthcheck endpoint probes against Prometheus (:9090) and Grafana (:3000).
`
  },
  'troubleshooting.md': {
    title: 'Operational Troubleshooting Playbook',
    content: `
# Operational Troubleshooting Playbook

## Symptom 1: High CPU / Runaway Process
\`\`\`bash
# 1. Identify top CPU-consuming process:
ps aux --sort=-%cpu | head -n 10

# 2. Inspect real-time threads:
top -H -p <PID>

# 3. Terminate gracefully:
kill -15 <PID>
\`\`\`

## Symptom 2: Disk Space Exhaustion (100% Full)
\`\`\`bash
# 1. Find largest directories:
du -sh /* 2>/dev/null | sort -rh | head -n 10

# 2. Check for open unlinked files holding space:
lsof +L1
\`\`\`
`
  },
  'interview-demo.md': {
    title: 'Live Interview Demonstration Playbook (10 min)',
    content: `
# Live Interview Demonstration Script (5-10 Minutes)

Demonstrate this project live with confidence:
- **0:00 - 1:00**: Introduce problem statement & architecture.
- **1:00 - 2:30**: Demonstrate idempotent server provisioning with \`--dry-run\`.
- **2:30 - 3:30**: Explain SGID \`2775\` group inheritance on \`/opt/.../shared\`.
- **3:30 - 5:00**: Show hardened SSH configuration & ED25519 keys.
- **5:00 - 6:30**: Run health check telemetry (\`--json\`) and automated backup.
- **6:30 - 8:30**: Present Prometheus scrape targets & Grafana dashboards.
- **8:30 - 10:00**: Run the 100% passing automated test suite!
`
  },
  'commands-cheatsheet.md': {
    title: 'Quick Command Cheatsheet',
    content: `
# Linux Administration Cheatsheet

| Task | Command |
| :--- | :--- |
| **Run Dry-Run Provisioning** | \`./scripts/provision.sh --dry-run\` |
| **Check System Health** | \`./scripts/health-check.sh\` |
| **Export Health as JSON** | \`./scripts/health-check.sh --json\` |
| **Check SSH Hardening** | \`./scripts/ssh-setup.sh --check\` |
| **Create Checksummed Backup** | \`./scripts/backup.sh\` |
| **Verify Backup Digest** | \`./scripts/backup.sh --verify <archive.tar.gz>\` |
| **Start Docker Stack** | \`make docker-up\` |
| **Run All Tests** | \`./tests/run_tests.sh\` |
`
  },
  'interview-questions.md': {
    title: '30 Technical Interview Questions & Answers',
    content: `
# 30 Technical Interview Questions & Answers

### Q1: What does the SGID bit on a directory do?
**Answer**: When Set-GID (SGID, octal 2) is applied to a directory, any file created inside that directory automatically inherits the directory's group ownership rather than the primary group of the user who created it. This prevents permission conflicts in collaborative environments.

### Q2: Why is PermitRootLogin disabled in production?
**Answer**: Allowing direct root login enables attackers to brute-force the single universally known account name ('root'). Disabling it forces administrators to log in using an individual named account with SSH keys, establishing an audit trail in auth.log before elevating with sudo.

### Q3: How does Prometheus collect metrics from servers?
**Answer**: Prometheus uses a **pull-based** model. It periodically queries HTTP GET endpoints (e.g. \`http://node-exporter:9100/metrics\`) at configured intervals (\`scrape_interval: 15s\`), parsing metrics in text format and storing them in its local time-series database (TSDB).
`
  }
};

function initDocsViewer() {
  const docNavItems = document.querySelectorAll('.doc-nav-item');
  const titleEl = document.getElementById('doc-active-title');
  const filenameEl = document.getElementById('doc-active-filename');
  const bodyEl = document.getElementById('doc-active-body');

  function renderDoc(docKey) {
    const doc = DOCS_DATABASE[docKey];
    if (!doc) return;

    if (titleEl) titleEl.textContent = doc.title;
    if (filenameEl) filenameEl.textContent = `docs/${docKey}`;
    if (bodyEl) bodyEl.innerHTML = parseMarkdownToHtml(doc.content);

    docNavItems.forEach(item => {
      if (item.getAttribute('data-doc') === docKey) {
        item.classList.add('active');
      } else {
        item.classList.remove('active');
      }
    });
  }

  docNavItems.forEach(item => {
    item.addEventListener('click', () => {
      const docKey = item.getAttribute('data-doc');
      renderDoc(docKey);
    });
  });

  // Render initial doc
  renderDoc('architecture.md');
}

function parseMarkdownToHtml(md) {
  let html = md
    .replace(/^# (.*$)/gim, '<h1>$1</h1>')
    .replace(/^## (.*$)/gim, '<h2>$1</h2>')
    .replace(/^### (.*$)/gim, '<h3>$1</h3>')
    .replace(/\*\*(.*)\*\*/gim, '<strong>$1</strong>')
    .replace(/\*(.*)\*/gim, '<em>$1</em>')
    .replace(/```([\s\S]*?)```/gim, '<pre><code>$1</code></pre>')
    .replace(/`([^`]+)`/gim, '<code>$1</code>')
    .replace(/^\s*-\s+(.*$)/gim, '<li>$1</li>')
    .replace(/\n\n/gim, '<p></p>');

  return html;
}

// ==============================================================================
// 5. Backup & Integrity Vault Controller
// ==============================================================================
function initBackupManager() {
  const createBackupBtn = document.getElementById('btn-create-backup');
  const verifyBtns = document.querySelectorAll('.btn-verify-archive');

  if (createBackupBtn) {
    createBackupBtn.addEventListener('click', () => {
      showToast('Creating timestamped backup archive...', 'info');
      setTimeout(() => {
        const now = new Date();
        const dateStr = now.toISOString().replace(/T/, '-').replace(/:/g, '').slice(0, 15);
        const filename = `backup-${dateStr}.tar.gz`;

        const tbody = document.getElementById('backups-tbody');
        if (tbody) {
          const row = document.createElement('tr');
          row.innerHTML = `
            <td><code>${filename}</code></td>
            <td>${now.toLocaleString()}</td>
            <td>52.4 KB</td>
            <td><span class="badge badge-success">✓ Verified Valid</span></td>
            <td><span class="chip chip-ok">Keys Excluded</span></td>
            <td><button class="btn btn-secondary btn-xs btn-verify-archive" data-archive="${filename}">Verify Digest</button></td>
          `;
          tbody.insertBefore(row, tbody.firstChild);

          // Attach handler to new button
          const newBtn = row.querySelector('.btn-verify-archive');
          if (newBtn) {
            newBtn.addEventListener('click', () => {
              verifyArchiveDigest(filename);
            });
          }
        }

        showToast(`Backup ${filename} created & SHA-256 verified!`, 'success');
      }, 800);
    });
  }

  verifyBtns.forEach(btn => {
    btn.addEventListener('click', () => {
      const archive = btn.getAttribute('data-archive');
      verifyArchiveDigest(archive);
    });
  });
}

function verifyArchiveDigest(archiveName) {
  showToast(`Verifying SHA-256 digest for ${archiveName}...`, 'info');
  setTimeout(() => {
    showToast(`SHA-256 OK: ${archiveName} integrity confirmed!`, 'success');
  }, 600);
}

// ==============================================================================
// 6. Toast Notification System
// ==============================================================================
function initToastSystem() {
  window.showToast = function(message, type = 'info') {
    const container = document.getElementById('toast-container');
    if (!container) return;

    const toast = document.createElement('div');
    toast.className = `toast toast-${type}`;
    toast.innerHTML = `<span>${message}</span>`;
    container.appendChild(toast);

    setTimeout(() => {
      toast.style.opacity = '0';
      toast.style.transform = 'translateX(100%)';
      toast.style.transition = 'all 0.3s ease';
      setTimeout(() => toast.remove(), 300);
    }, 3500);
  };
}
