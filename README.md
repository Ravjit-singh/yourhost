# YourHost

A lightweight, cross-platform **Minecraft Bedrock Dedicated Server** manager with a mobile-friendly web dashboard, **direct Google Drive sync** (no `rclone` required), multi-host locking, and an Aternos-style **Players & Permissions** panel.

> **Version:** `v1.3` — Unified Cross-Platform Hosting & Direct Drive Sync

---

## Features

* **Unified Cross-Platform Runtime:** Automatically detects your OS and downloads the official Minecraft Bedrock server binary on first launch:
  * **Windows x64:** Runs native `bedrock_server.exe` (`bin-win`).
  * **Linux x64:** Runs native `bedrock_server` (`bin-linux`).
  * **Android (Termux):** Installs `proot-distro` Debian + **Box64** and translates `x86_64` `bedrock_server` on ARM64 hardware.
* **Lightweight Release Bundle (~0.5 MB):** Only ships the Node.js backend (`server.js`, `syncManager.js`) and modular frontend (`public/`). Your worlds, configs, permissions, and server binaries stay separate and preserved during updates.
* **Direct Google Drive Sync ("Pass-the-Torch" Hosting):**
  * Built-in Google Drive API v3 client—no `rclone` installation needed.
  * **Host-only authorization:** Only the server host links their Google Cloud Desktop App OAuth Client ID & Secret once.
  * **Friend Sync Keys (`YH2:...`):** Share one key with trusted friends so they can join, pull, and host locally with zero Google Cloud setup.
  * **Atomic snapshots:** Bundles `worlds/`, `server.properties`, `permissions.json`, `allowlist.json`, `banned_players.json`, and `players_cache.json` into SHA-256-verified `.tar.gz` archives.
  * **Smart pack sync:** Bundles custom `resource_packs/` and `behavior_packs/` (skipping built-in Mojang packs) into a single archive and only re-uploads when changed.
  * **Multi-host lock & safety:** Uses `host.lock` with a live heartbeat to prevent two hosts from overwriting each other. If auto-push fails on Stop, Node stays open and saves a recovery snapshot in `backups/unsynced-*.tar.gz`.
  * **History pruning & rollback:** Keeps the last **3** snapshots by default (configurable up to 20) and supports one-click rollback.
* **Players & Permissions Panel:**
  * Live online player list with instant `role`, `gamemode`, `msg`, `tp`, `clear effects`, `kill`, `kick`, and `ban` actions.
  * Individual role editor (`permissions.json`: `visitor`, `member`, `operator`) with automatic XUID-to-gamertag resolution.
  * Allowlist manager (`allowlist.json`) with live toggle and `ignoresPlayerLimit`.
  * Persistent **Ban Guard** (`banned_players.json`) that auto-kicks banned players on connect and syncs across all hosts.

---

## One-Line Installation

Pick the command for your terminal on a fresh device:

| Platform | Install Command |
| :--- | :--- |
| **Windows (PowerShell)** | `irm https://raw.githubusercontent.com/Ravjit-singh/yourhost/main/install.ps1 \| iex` |
| **Android (Termux), Linux, or Git Bash** | `curl -fsSL https://raw.githubusercontent.com/Ravjit-singh/yourhost/main/install.sh \| bash` |

> *On a brand-new Termux install where `curl` isn't present yet, run `pkg install -y curl` first.*

---

## Starting YourHost

| Platform | How to Launch |
| :--- | :--- |
| **Windows** | Double-click the **YourHost** Desktop shortcut or run `%USERPROFILE%\YourHost\start-yourhost.cmd` |
| **Android (Termux)** | Run `yourhost` |
| **Linux** | Run `~/.local/bin/yourhost` |

Open the dashboard at **`http://localhost:3005`** (or `http://<your-local-ip>:3005` from another device on the same Wi-Fi).  
Minecraft Bedrock connects on port **`19132` (UDP)**.

---

## Setting Up Google Drive Sync

### For the Host (One-Time Setup)
1. Open the dashboard and go to the **Cloud Sync** tab.
2. In **Google Cloud Console**, enable the **Google Drive API**, configure **Google Auth Platform** (Audience: External, add your Gmail under **Test users**), and create a **Desktop app** OAuth Client ID.
3. Paste your **Client ID** and **Client Secret** under **1. Host Authorization** and click **1. Authorize Google Drive**. Complete the browser sign-in.
4. Under **2. Shared Folder & Sync Settings**, enter your **Host Name**, paste a Google Drive folder URL (or leave blank to auto-create `YourHost-Shared`), check **Enable Sync**, and click **Save Settings** → **Test Connection**.
5. Click **Push World & Changed Packs** (or Start & Stop the server once) to create **Revision `#1`**.

### For Friends (Zero Google Login)
1. On the Host's **Cloud Sync** tab, click **Copy Friend Sync Key (`YH2`)**.
2. Send that key privately to trusted friends.
3. On their device, they open YourHost → **Cloud Sync**, paste the `YH2:...` key under **Friend Joining a Server?**, enter their own **Host Name**, and click **Join & Link**.
4. From then on, hitting **Start** pulls the newest world and locks `host.lock`; hitting **Stop** pushes their progress back and unlocks it for the next host.

> **Security Note:** A `YH2:` Friend Sync Key contains the OAuth refresh token for the authorized Google account. Only share it with trusted friends (a dedicated Google account for the server is recommended), and never commit `sync_auth.json` or `sync_config.json` to GitHub. You can revoke access anytime in your Google Account Security settings.

---

## Project Structure

```text
yourhost/
├── server.js          # Express + Socket.IO backend, Bedrock runner & auto-updater
├── syncManager.js     # Built-in Google Drive API v3 client, locking & pack bundler
├── package.json
├── icon-512.png       # Optional dashboard logo
└── public/
    ├── index.html     # Dashboard UI
    └── app.js         # Client logic (Socket.IO, Cloud Sync, Players panel)
```

---

## License

See the [LICENCE](./LICENCE) file for details.
