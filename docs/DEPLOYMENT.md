# Deployment Guide

Claude Code Log Viewer is a local tool. It runs on your own machine and is never deployed to a server, cloud provider, or container. This document covers how to install it, how it integrates with the OS service layer, and how releases are cut.

---

## Distribution

The tool is distributed via GitHub. There's no package registry (no npm, no pip, no brew formula). Users clone or download from the repository.

```bash
git clone https://github.com/your-username/claude-logviewer.git
```

For tagged releases, GitHub Releases are used to provide versioned zip/tar archives as an alternative to cloning.

---

## Installation

The install process is different per platform. In all cases, the tool lands at `~/.claude/cc-logviewer/` and a system service is registered to start it automatically.

### macOS

Run the install script from the repo root:

```bash
bash install-macos.sh
```

What it does:
- Copies the project to `~/.claude/cc-logviewer/`
- Creates a LaunchAgent plist at `~/Library/LaunchAgents/com.claudecode.logviewer.plist`
- Loads the agent with `launchctl load`

The LaunchAgent starts the server at login and keeps it running. If it crashes, launchd restarts it automatically.

To check status:

```bash
launchctl list | grep claudecode
```

To stop it:

```bash
launchctl unload ~/Library/LaunchAgents/com.claudecode.logviewer.plist
```

### Linux

Run the Linux service manager script:

```bash
bash linux_service_manager.sh install
```

What it does:
- Copies the project to `~/.claude/cc-logviewer/`
- Creates a systemd user service unit at `~/.config/systemd/user/cc-logviewer.service`
- Enables and starts the service with `systemctl --user`

The systemd unit runs as a user service (not root). It starts on login and restarts on failure.

To check status:

```bash
systemctl --user status cc-logviewer
```

To view logs:

```bash
journalctl --user -u cc-logviewer -f
```

To stop it:

```bash
systemctl --user stop cc-logviewer
```

To disable it from starting at login:

```bash
systemctl --user disable cc-logviewer
```

### Windows

Run the PowerShell install script:

```powershell
.\install-windows.ps1
```

Windows uses NSSM (Non-Sucking Service Manager) to wrap the Python process as a Windows service. NSSM is bundled with the install. The service runs under your user account.

---

## Service Details

| Platform | Mechanism | Config Location |
|---|---|---|
| macOS | LaunchAgent | `~/Library/LaunchAgents/com.claudecode.logviewer.plist` |
| Linux | systemd user service | `~/.config/systemd/user/cc-logviewer.service` |
| Windows | NSSM | Windows Services registry |

The server always listens on `localhost:8001`. That port is hardcoded — it's a local tool and port conflicts should be resolved by stopping whatever else is on 8001.

Install target for all platforms: `~/.claude/cc-logviewer/`

---

## Uninstalling

Each platform has a matching uninstall script:

- macOS: `bash uninstall-macos.sh`
- Linux: `bash uninstall-linux.sh`
- Windows: `.\uninstall-windows.ps1`

These stop the service, remove the service registration, and delete `~/.claude/cc-logviewer/`. The `data/` directory inside the install path is also removed, so if you want to keep extracted logs, back them up first.

---

## Running Without a Service

If you don't want the service installed, you can run the server directly from the source tree:

```bash
# macOS/Linux
bash run-source-linux.sh

# macOS alternative
bash run-source-mac.sh

# Windows
run-source-windows.bat
```

These scripts just run `python3 src/backend/server-daemon.py` directly. The server stays alive as long as the terminal is open.

---

## Release Process

There's no CI/CD pipeline pushing to a server. Releases are purely for distribution packaging.

1. Bump the version number in `CHANGELOG.md` and `VERSION_MAP.md`
2. Commit: `git commit -m "chore: bump version to X.Y.Z"`
3. Tag the commit: `git tag vX.Y.Z`
4. Push with tags: `git push && git push --tags`
5. Create a GitHub Release from the tag with a changelog excerpt as the description

GitHub automatically generates zip/tar archives for each tagged release. No build step required since there's no compilation — it's pure Python and vanilla JS.

---

## What This Tool Does NOT Do

- No Docker. No containerization of any kind.
- No cloud deployment. Never runs on a server.
- No CI/CD deployment pipeline.
- No automatic updates. Users pull the latest from git manually or re-download a release.
- No HTTPS. Localhost only, plain HTTP is fine.
- No multi-user support. One instance per machine, one user.
