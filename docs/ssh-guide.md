# OpenSSH Administration & Key-Based Authentication Guide

This document provides a comprehensive guide to OpenSSH server configuration, modern asymmetric cryptography (ED25519), access control, and security hardening.

---

## 1. SSH Architecture & Fundamentals

### What is SSH?
Secure Shell (SSH) is a cryptographic network protocol for operating network services securely over an unsecured network. It provides encrypted terminal sessions, remote command execution, and secure file transfer (SFTP/SCP).

### SSH Client vs. SSH Daemon:
- **SSH Client (`ssh`)**: The client-side binary used to initiate secure connections to a remote host.
- **SSH Daemon (`sshd`)**: The background daemon listening for incoming connection requests (default port `22`), handling key exchange, user authentication, and pseudo-terminal allocation.

---

## 2. Asymmetric Cryptography & SSH Keys

SSH key-based authentication uses asymmetric cryptography, which relies on a mathematically related key pair:

```
+------------------------------------+        +------------------------------------+
|            PRIVATE KEY             |        |             PUBLIC KEY             |
|         (~/.ssh/id_ed25519)        |        |       (~/.ssh/id_ed25519.pub)      |
|------------------------------------|        |------------------------------------|
| • Kept strictly on the client      |        | • Placed on remote servers         |
| • NEVER SHARED OR COMMITTED TO GIT |        | • Appended to ~/.ssh/authorized_keys|
| • Protected by passphrase          |        | • Safe to transmit publicly        |
| • Mode: chmod 600                  |        | • Mode: chmod 644                  |
+------------------------------------+        +------------------------------------+
```

### Why ED25519 over RSA?
1. **Security**: Based on Curve25519; offers superior resistance to side-channel attacks.
2. **Performance**: Significantly faster signature generation and verification.
3. **Compact Size**: Shorter key representation (68 characters vs. 500+ for RSA-4096), reducing log overhead and transmission time.

### Generating an ED25519 Key Pair:
```bash
ssh-keygen -t ed25519 -C "admin@linux-server" -f ~/.ssh/id_ed25519
```

---

## 3. The Authentication Handshake

1. **Client Request**: The client requests an SSH session and sends the public key ID.
2. **Challenge Generation**: The server checks its `~/.ssh/authorized_keys` file. If the key is present, the server generates a cryptographically random challenge string and encrypts it with the client's public key.
3. **Decryption**: The client decrypts the challenge using its local private key (`id_ed25519`).
4. **Signature**: The client computes a digital signature of the decrypted challenge and sends it back to the server.
5. **Verification**: The server verifies the signature using the stored public key. If valid, authentication succeeds without sending the private key across the network.

---

## 4. Strict File System Permissions

OpenSSH enforces strict permission checks (known as `StrictModes`). If permission bits on the `.ssh` directory or `authorized_keys` file are too open (writable by group or others), `sshd` will reject the connection to prevent unauthorized tampering.

| Path | Required Owner | Required Permission | Command |
| :--- | :--- | :---: | :--- |
| **`~/.ssh/`** | Target User | `0700` (`rwx------`) | `chmod 700 ~/.ssh` |
| **`~/.ssh/authorized_keys`** | Target User | `0600` (`rw-------`) | `chmod 600 ~/.ssh/authorized_keys` |
| **`~/.ssh/id_ed25519` (Private)** | Local Client User | `0600` (`rw-------`) | `chmod 600 ~/.ssh/id_ed25519` |
| **`~/.ssh/id_ed25519.pub` (Public)** | Local Client User | `0644` (`rw-r--r--`) | `chmod 644 ~/.ssh/id_ed25519.pub` |

---

## 5. Security Hardening Configuration

In this project, SSH security directives are provisioned via `/etc/ssh/sshd_config.d/99-security-hardening.conf`:

```text
Port 22
Protocol 2
PermitRootLogin no
MaxAuthTries 3
PubkeyAuthentication yes
PasswordAuthentication yes
PermitEmptyPasswords no
X11Forwarding no
AllowAgentForwarding no
ClientAliveInterval 300
ClientAliveCountMax 2
LoginGraceTime 60
```

### Explanations of Key Directives:
- **`PermitRootLogin no`**: Disallows direct root login over SSH, forcing administrators to log in as a standard user (`linuxadmin`) and escalate privileges via `sudo`.
- **`MaxAuthTries 3`**: Mitigates brute-force attacks by terminating connections after 3 failed attempts.
- **`ClientAliveInterval 300` & `ClientAliveCountMax 2`**: Sends keep-alive signals every 5 minutes and drops unresponsive / stale sessions after 10 minutes.
- **`X11Forwarding no`**: Disables graphical X11 forwarding to eliminate potential X-server injection vulnerabilities.

---

## 6. WSL2 Specifics vs. Production Servers

### WSL2 Environment:
- In WSL2, the Linux kernel runs inside an internal virtualized NAT network.
- OpenSSH listens locally on `127.0.0.1:22`.
- You connect directly from Windows PowerShell using:
  ```powershell
  ssh linuxadmin@localhost -p 22
  ```

### Production Cloud Server (AWS EC2 / Bare Metal):
- On a public cloud instance, you bind SSH to a private VPC subnet or firewall (Security Group) allowing traffic only from trusted corporate VPN IP CIDRs.
- Once public keys are deployed, `PasswordAuthentication no` is enforced to eliminate password-based brute force completely.
