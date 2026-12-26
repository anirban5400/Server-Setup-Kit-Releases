# Server Setup Kit

Deploy and manage Docker applications on your Ubuntu server from a web dashboard.

**Current version: 1.2.0** · [Download the release](releases/server-setup-kit-1.2.0.tar.gz)

Anyone can download and install Server Setup Kit. To use it, **ask Anirban for a license key** for your console domain. You can contact Anirban through [GitHub](https://github.com/anirban5400).

## Server requirements

| Requirement | Minimum |
|---|---|
| Operating system | Ubuntu 22.04 or 24.04 (64-bit), with systemd |
| CPU | 1 vCPU |
| Memory | 1 GB RAM; 2 GB or more recommended for running applications |
| Disk | 10 GB free space, plus space for your applications |
| Access | Root or sudo access through SSH |
| Network | Internet connection, open ports 80 and 443, and a domain pointing to the server |

You don't need to install Docker or the other software yourself. The installer automatically installs anything missing:

- **Docker and Docker Compose** to run the console and your applications
- **Nginx** to serve your domains
- **Certbot** to create free HTTPS certificates
- **Python 3, Git, curl**, and other small tools used for installation and deployment

MySQL, MongoDB, and DbGate are optional. The installer does not install them, and Server Setup Kit works without them. You can deploy applications that don't need a database. If an application needs MySQL or MongoDB, connect the server to an existing shared database server.

## 1. Point your domain to your server

In your domain's DNS settings, add these records:

| Record | Value |
|---|---|
| `ssk.example.com` | Your server's IP address |
| `*.example.com` | Your server's IP address |

Replace `example.com` with your own domain. Make sure ports 80 and 443 are open on your server.

## 2. Install

Connect to a new **Ubuntu 22.04 or 24.04** server using SSH and run:

```bash
# Download the installer from this public repository, then run it
curl -fsSL https://raw.githubusercontent.com/anirban5400/Server-Setup-Kit-Releases/main/install.sh -o /tmp/server-setup-kit-install.sh \
  && sudo bash /tmp/server-setup-kit-install.sh
```

The installer asks for two domains:

- **Main domain:** `example.com`. Your applications will use subdomains such as `app.example.com`.
- **Console domain:** press Enter to use `ssk.example.com`, or enter another domain.

It then installs any missing required software, downloads and verifies the release, and installs Server Setup Kit automatically.

## 3. Get your license and sign in

1. Ask Anirban for a license key. Send Anirban **your name** and **your console domain**, for example `ssk.example.com`.
2. Show your generated login details on the server:

```bash
# Show the initial username and password. Keep these private.
sudo grep '^SSK_OPERATOR_' /opt/server-setup-kit/.env
```

3. Open `https://ssk.example.com/login` and sign in.
4. Paste your license key, click **Check license**, and then click **Activate license**.

The dashboard and MCP stay locked until you enter a valid license for that domain. To renew, ask Anirban for a new key and enter it in **Settings → License**.

## Update

Run this on a server where Server Setup Kit is already installed:

```bash
# Download the latest installer and update, keeping settings and license
curl -fsSL https://raw.githubusercontent.com/anirban5400/Server-Setup-Kit-Releases/main/install.sh -o /tmp/server-setup-kit-install.sh \
  && sudo bash /tmp/server-setup-kit-install.sh --update
```

Updating keeps your applications, settings, and license.

## Install from a downloaded file

If you downloaded the release manually or received it through Google Drive, download the installer as well and run:

```bash
curl -fsSL https://raw.githubusercontent.com/anirban5400/Server-Setup-Kit-Releases/main/install.sh -o /tmp/server-setup-kit-install.sh \
  && sudo bash /tmp/server-setup-kit-install.sh --archive ./server-setup-kit-1.2.0.tar.gz
```

Use the installer from the same version as the downloaded release.
