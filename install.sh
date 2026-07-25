#!/bin/bash

# ==========================================
# Terminal Color Codes
# ==========================================
C_CYAN='\e[36m'
C_GREEN='\e[32m'
C_YELLOW='\e[33m'
C_RED='\e[31m'
C_MAGENTA='\e[35m'
C_BOLD='\e[1m'
C_RESET='\e[0m'

clear

# ==========================================
# Responsive ASCII Art Header (YourHost)
# ==========================================
# Fetch terminal width (with fallbacks for maximum compatibility)
TERM_WIDTH=$(tput cols 2>/dev/null || stty size 2>/dev/null | awk '{print $2}' || echo 80)

if [ "$TERM_WIDTH" -ge 60 ]; then
    # Large layout for wide terminals
    ASCII_ART=$(cat << "EOF"
   __  __                     __  __           __ 
   \ \/ /___  __  _______    / / / /___  _____/ /_
    \  / __ \/ / / / ___/   / /_/ / __ \/ ___/ __/
    / / /_/ / /_/ / /      / __  / /_/ (__  ) /_  
   /_/\____/\__,_/_/      /_/ /_/\____/____/\__/  
EOF
)
elif [ "$TERM_WIDTH" -ge 42 ]; then
    # Medium layout for standard portrait mobile screens
    ASCII_ART=$(cat << "EOF"
   __  __             __ __         __ 
   \ \/ /__  __ ______/ // /__  ___ / /_
    \  / _ \/ // / __/ _  / _ \(_-</ __/
    /_/\___/\_,_/_/ /_//_/\___/___/\__/ 
EOF
)
else
    # Small condensed layout for very narrow terminals
    ASCII_ART=$(cat << "EOF"
   __ __         __ __       __
   \ V /__ _  _ | || |___ __| |_
    | |/ _` || || || / _ \_-<  _|
    |_|\__/_||_||_||_\___/__/\__|
EOF
)
fi

echo -e "${C_CYAN}${C_BOLD}"
# Dynamically center the chosen ASCII art block based on terminal width
while IFS= read -r line; do
    pad=$(( (TERM_WIDTH - ${#line}) / 2 ))
    [ $pad -lt 0 ] && pad=0
    printf "%*s%s\n" $pad "" "$line"
done <<< "$ASCII_ART"
echo -e "${C_RESET}"

# ==========================================
# Preserved Original Script Logic
# ==========================================
echo -e "${C_MAGENTA}${C_BOLD}=================================================${C_RESET}"
echo -e "${C_GREEN}${C_BOLD}     Starting Minecraft Bedrock + UI Setup...    ${C_RESET}"
echo -e "${C_MAGENTA}${C_BOLD}=================================================${C_RESET}\n"

# 1. Install Termux requirements
echo -e "${C_YELLOW}[1/4] Installing Termux dependencies...${C_RESET}"
pkg update -y
pkg install proot-distro wget unzip termux-api -y

# 2. Install Debian
echo -e "\n${C_YELLOW}[2/4] Setting up Debian subsystem...${C_RESET}"
proot-distro install debian

# 3. Configure Debian and Download Files
echo -e "\n${C_YELLOW}[3/4] Forging container environment... (This may take a minute)${C_RESET}"

# Execute commands directly inside Debian
proot-distro login debian -- bash -c '
export DEBIAN_FRONTEND=noninteractive

echo "-> Installing base dependencies & Minecraft Network Libs..."
apt update -y > /dev/null 2>&1
apt install wget unzip nodejs gnupg libcurl4 libcurl3-gnutls -y > /dev/null 2>&1

echo "-> Installing Box64 (x86_64 Translator for Android)..."
wget -q https://raw.githubusercontent.com/Pi-Apps-Coders/box64-debs/master/box64.list -O /etc/apt/sources.list.d/box64.list
wget -qO- https://raw.githubusercontent.com/Pi-Apps-Coders/box64-debs/master/KEY.gpg | gpg --dearmor --yes -o /etc/apt/trusted.gpg.d/box64-debs-archive-keyring.gpg
apt update -y > /dev/null 2>&1
apt install box64-android -y > /dev/null 2>&1

mkdir -p /root/server
cd /root/server

echo "-> Fetching Minecraft & UI Bundle from GitHub..."
wget -q -O bundle.zip https://github.com/Ravjit-singh/yourhost/releases/download/v1.2/backend_bundle_v1.2.zip

echo "-> Extracting files..."
unzip -o bundle.zip > /dev/null 2>&1
rm bundle.zip

chmod +x bedrock_server

echo "-> Fetching Native Playit Binary (UDP Game Tunnel)..."
wget -q https://github.com/playit-cloud/playit-agent/releases/latest/download/playit-linux-aarch64 -O /usr/local/bin/playit
chmod +x /usr/local/bin/playit

echo "-> Forging Container Boot Script..."
cat << "EOF_SCRIPT" > /root/start.sh
#!/bin/bash
echo -e "\e[36m[DEBIAN] Igniting Playit UDP Tunnel...\e[0m"
playit --secret-path /root/server/playit.toml &

echo -e "\e[32m[DEBIAN] Igniting YourHost Core...\e[0m"
cd /root/server && node server.js
EOF_SCRIPT

chmod +x /root/start.sh
'

# 4. Final Polish & Launch
echo -e "\n${C_YELLOW}[4/4] Setup complete! Binding system shortcuts...${C_RESET}"

# Create a permanent shortcut in Termux
echo 'proot-distro login debian -- bash /root/start.sh' > $PREFIX/bin/start-mc
chmod +x $PREFIX/bin/start-mc

echo -e "${C_GREEN}✔️  Container shortcut created!${C_RESET}"
echo -e "${C_CYAN}    To launch manually in the future, just type: ${C_BOLD}start-mc${C_RESET}\n"

# Tell Termux to open the user's web browser to your custom frontend
echo -e "${C_MAGENTA}🚀 Opening Web UI...${C_RESET}"
termux-open-url http://localhost:3005

# Failsafe: Kill any old processes running on port 3005 to prevent jams
proot-distro login debian -- bash -c "pkill node; pkill playit" > /dev/null 2>&1

# Boot the backend!
echo -e "${C_GREEN}${C_BOLD}Starting Server Engine...${C_RESET}"
start-mc
