#!/usr/bin/env bash
set -euo pipefail

BUNDLE_URL="https://github.com/Ravjit-singh/yourhost/releases/latest/download/yourhost-bundle.zip"
PS1_URL="https://raw.githubusercontent.com/Ravjit-singh/yourhost/main/install.ps1"

# --- CASE 1: WINDOWS (Git Bash / MSYS / Cygwin) ---
case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*)
        echo ">>> Windows detected. Handing off to PowerShell installer..."
        powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "irm '$PS1_URL' | iex"
        exit 0
        ;;
esac

# --- CASE 2: ANDROID TERMUX (proot-distro Debian + Box64) ---
if [ -n "${TERMUX_VERSION:-}" ] || [ -d "/data/data/com.termux" ]; then
    echo ">>> Detected Android Termux. Installing proot-distro Debian + Box64..."
    pkg update -y
    pkg install -y proot-distro curl unzip

    if [ ! -d "$PREFIX/var/lib/proot-distro/installed-rootfs/debian" ]; then
        proot-distro install debian
    fi

    proot-distro login debian -- env BUNDLE_URL="$BUNDLE_URL" bash -s << 'DEBIAN_EOF'
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

echo "[1/4] Installing base packages inside Debian..."
apt-get update -y
apt-get install -y curl unzip tar ca-certificates gnupg

# Install Node.js LTS (Node 20+) if missing or too old
if ! command -v node >/dev/null 2>&1 || [ "$(node -v | sed 's/v//' | cut -d. -f1)" -lt 18 ]; then
    echo "[2/4] Installing Node.js 20 LTS..."
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
    apt-get install -y nodejs
fi

# Install Box64 on ARM64 devices so x86_64 bedrock_server runs natively
ARCH="$(uname -m)"
if [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "arm64" ]; then
    if ! command -v box64 >/dev/null 2>&1; then
        echo "[3/4] Installing Box64 for ARM64..."
        curl -fsSL https://ryanfortner.github.io/box64-debs/box64.list -o /etc/apt/sources.list.d/box64.list
        curl -fsSL https://ryanfortner.github.io/box64-debs/KEY.gpg | gpg --dearmor -o /etc/apt/trusted.gpg.d/box64-debs-archive-keyring.gpg
        apt-get update -y
        apt-get install -y box64-generic-arm || apt-get install -y box64 || echo "[WARN] Box64 apt install failed; install box64 manually inside Debian."
    fi
fi

echo "[4/4] Downloading YourHost bundle..."
mkdir -p /root/server
cd /root/server
curl -fsSL "$BUNDLE_URL" -o yourhost-bundle.zip
unzip -oq yourhost-bundle.zip
rm -f yourhost-bundle.zip
[ -f package.json ] || npm init -y >/dev/null
npm install --omit=dev --no-audit --no-fund
DEBIAN_EOF

    cat > "$PREFIX/bin/yourhost" << 'LAUNCHER_EOF'
#!/usr/bin/env bash
termux-wake-lock 2>/dev/null || true
trap 'termux-wake-unlock 2>/dev/null || true' EXIT
proot-distro login debian -- bash -c "cd /root/server && node server.js"
LAUNCHER_EOF
    chmod +x "$PREFIX/bin/yourhost"

    echo ""
    echo ">>> YourHost installed on Termux! <<<"
    echo "Start anytime by typing:  yourhost"
    echo "Dashboard URL:            http://localhost:3005"
    exit 0
fi

# --- CASE 3: NATIVE LINUX (Debian/Ubuntu, Fedora, Arch) ---
echo ">>> Detected Native Linux ($(uname -m)). Installing YourHost..."
INSTALL_DIR="$HOME/yourhost"
SUDO=""
[ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1 && SUDO="sudo"

if command -v apt-get >/dev/null 2>&1; then
    $SUDO apt-get update -y
    $SUDO apt-get install -y curl unzip tar ca-certificates
    if ! command -v node >/dev/null 2>&1 || [ "$(node -v | sed 's/v//' | cut -d. -f1)" -lt 18 ]; then
        curl -fsSL https://deb.nodesource.com/setup_20.x | $SUDO -E bash -
        $SUDO apt-get install -y nodejs
    fi
elif command -v dnf >/dev/null 2>&1; then
    $SUDO dnf install -y curl unzip tar nodejs npm
elif command -v pacman >/dev/null 2>&1; then
    $SUDO pacman -Sy --noconfirm curl unzip tar nodejs npm
else
    echo "[WARN] Unknown package manager. Make sure node (18+), npm, curl, unzip, and tar are installed."
fi

mkdir -p "$INSTALL_DIR"
cd "$INSTALL_DIR"
curl -fsSL "$BUNDLE_URL" -o yourhost-bundle.zip
unzip -oq yourhost-bundle.zip
rm -f yourhost-bundle.zip
[ -f package.json ] || npm init -y >/dev/null
npm install --omit=dev --no-audit --no-fund

mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/yourhost" << EOF
#!/usr/bin/env bash
cd "$INSTALL_DIR" && node server.js
EOF
chmod +x "$HOME/.local/bin/yourhost"

echo ""
echo ">>> YourHost installed at $INSTALL_DIR! <<<"
echo "Run anytime with:  $HOME/.local/bin/yourhost"
echo "Dashboard URL:     http://localhost:3005"
