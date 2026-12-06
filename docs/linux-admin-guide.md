# Linux Administration Core Handbook

This guide covers core Linux systems administration concepts, explaining how they work, why they exist, and how they are implemented in this project.

---

## 1. User & Group Management

### Key Concepts:
- **User Identifier (UID)**: A unique numerical ID assigned by the Linux kernel to every user account (`0` is reserved for `root`, `1000+` are regular human users).
- **Group Identifier (GID)**: A unique numerical ID assigned to a group of users to facilitate collective access control.
- **Primary Group**: The default group assigned to files created by the user (defined in the 4th field of `/etc/passwd`).
- **Supplementary Groups**: Additional secondary groups assigned to a user (e.g., `sudo`, `docker`, `sysadmins`) allowing shared permissions without altering primary group identity.

### Key System Database Files:
1. **`/etc/passwd`**: Stores user account metadata (Username:PasswordPlaceholder:UID:GID:GECOS:HomeDir:Shell).
2. **`/etc/group`**: Stores group metadata (GroupName:PasswordPlaceholder:GID:UserList).
3. **`/etc/shadow`**: Stores encrypted user passwords and expiration dates, readable only by `root` (permission `0640` or `0600`).

### Commands Used in Provisioning:
- **Check user existence**: `id -u <username>` or `getent passwd <username>`
- **Create group**: `groupadd <groupname>`
- **Create user**: `useradd -m -d /home/<user> -s /bin/bash -g <primary_group> <username>`
  - `-m`: Create home directory if absent.
  - `-d`: Specify home directory path.
  - `-s`: Set default login shell.
  - `-g`: Set primary group.
- **Add to supplementary groups**: `usermod -aG <group1,group2> <username>`
  - `-a`: Append (crucial to avoid overwriting existing group memberships).
  - `-G`: Supplementary group list.

---

## 2. Linux File Permissions & Special Bits

### Standard Permission Triads:
Permissions in Linux are divided into three entities:
1. **Owner (`u`)**: The user who owns the file.
2. **Group (`g`)**: The group associated with the file.
3. **Others (`o`)**: All other users on the system.

| Bit | Symbol | Value | Meaning on Files | Meaning on Directories |
| :---: | :---: | :---: | :--- | :--- |
| **Read** | `r` | 4 | Can view file content | Can list contents (`ls`) |
| **Write** | `w` | 2 | Can modify or truncate file | Can create, delete, or rename files in the directory |
| **Execute** | `x` | 1 | Can run as executable / binary | Can enter directory (`cd`) and access files inside |

### Special Permission Bits:
1. **SGID (Set-GID) on Directories (`chmod 2775`)**:
   - *Value*: `2000` in octal (represented as `rwxrwsr-x`).
   - *Behavior*: Any new file or subdirectory created inside this directory automatically inherits the **group ownership of the parent directory**, rather than the primary group of the creating user.
   - *Project Usage*: Used on `/opt/linux-admin-monitoring/shared` to allow collaboration among all members of the `sysadmins` group without permission conflicts.
2. **Sticky Bit on Directories (`chmod 1777`)**:
   - *Value*: `1000` in octal (represented as `rwxrwxrwt`).
   - *Behavior*: Users can write and create files, but only the file owner (or root) can delete or rename their own files (used on `/tmp`).
3. **SUID (Set-UID) on Executables (`chmod 4755`)**:
   - *Value*: `4000` in octal (`rwsr-xr-x`). Allows users to execute a binary with the permissions of the file owner (e.g., `/usr/bin/passwd`).

---

## 3. Sudo Privileges & Sudoers Architecture

- **`sudo` (SuperUser DO)**: Allows permitted users to execute commands with elevated root privileges while preserving an audit trail.
- **`/etc/sudoers` & `/etc/sudoers.d/`**: The security policy configuration files for sudo.
- **Rule of Safety**: Never edit `/etc/sudoers` directly with standard text editors. Always use `visudo`, which validates syntax before saving to prevent locking administrators out of the system.

---

## 4. Process & Service Management

### Process Monitoring Commands:
- **`ps aux`**: Snapshot of all running processes (`a` = all users, `u` = user-oriented format, `x` = processes without controlling tty).
- **`top` / `htop`**: Interactive, real-time process viewer showing CPU, memory, and load averages.
- **Signals**:
  - `SIGTERM (15)`: Polite request for process termination, allowing graceful cleanup.
  - `SIGKILL (9)`: Immediate, uncatchable termination by the Linux kernel.
  - `SIGHUP (1)`: Hangup signal, commonly used to tell daemons to reload configuration files without restarting.

### Systemd & Service Management:
- **Check service status**: `systemctl status ssh`
- **Start / Stop service**: `systemctl start ssh` / `systemctl stop ssh`
- **Enable service on boot**: `systemctl enable ssh`
- **View journal logs**: `journalctl -u ssh -n 50 --no-pager`

---

## 5. Structured Logging & Auditing

- **Log Directory Structure**: `/var/log/` holds system and application logs.
- **Project Logging**: Structured logs written to `logs/system.log` and `/var/log/sysadmin/`.
- **Log Rotation (`logrotate`)**: Manages automatic compression, rotation, and deletion of aging log files to prevent storage exhaustion.
