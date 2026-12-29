#!/bin/bash
set -e

# ANSI Color Codes
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color

echo -e "${CYAN}${BOLD}============================================================${NC}"
echo -e "${CYAN}${BOLD} Starting Debian Server Environment Setup...${NC}"
echo -e "${CYAN}${BOLD}============================================================${NC}"

# Clean up broken / legacy third-party repository lists if present
sudo rm -f /etc/apt/sources.list.d/charm.list

# Step 1: System Update & Upgrade
echo -e "\n${YELLOW}[1/11] Updating system package index and upgrading packages...${NC}"
sudo apt update && sudo apt upgrade -y

# Step 2: Bootstrap prerequisites for cloning and key management
echo -e "\n${YELLOW}[2/11] Installing initial bootstrap dependencies...${NC}"
sudo apt install -y git curl gpg ca-certificates

# Step 3: Clone dotfiles repository if not already cloned
if [ ! -d "$HOME/dotfiles" ]; then
    echo -e "\n${YELLOW}[3/11] Cloning dotfiles repository...${NC}"
    git clone https://github.com/Ijon6k/dotfiles-debianserver.git "$HOME/dotfiles"
else
    echo -e "\n${YELLOW}[3/11] Dotfiles repository already exists at $HOME/dotfiles.${NC}"
fi

# Step 4: Install essential APT packages (including clipboard utilities for Micro)
echo -e "\n${YELLOW}[4/11] Installing essential system packages and clipboard utilities...${NC}"
sudo apt install -y \
    curl wget git stow zsh tmux htop fzf nmap btop unzip lsof ssh \
    gpg ca-certificates xclip xsel wl-clipboard network-manager \
    earlyoom ncdu unattended-upgrades

# Step 5: Install terminal utilities & editors (Micro, LF, Zoxide, Glow, Fastfetch, Bottom)
echo -e "\n${YELLOW}[5/11] Installing standalone CLI tools and editors...${NC}"

# Micro Editor
echo -e "  -> Installing Micro editor..."
(
    cd /tmp
    curl -fsSL https://getmic.ro | bash
    sudo mv -f micro /usr/local/bin/
)

# LF File Manager
echo -e "  -> Installing LF terminal file manager..."
(
    cd /tmp
    curl -sL https://github.com/gokcehan/lf/releases/latest/download/lf-linux-amd64.tar.gz | tar -xz
    sudo mv -f lf /usr/local/bin/
)

# Zoxide
echo -e "  -> Installing Zoxide (smart cd)..."
curl -sS https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | bash

# Glow (via official GitHub deb release)
echo -e "  -> Installing Glow markdown reader..."
GLOW_LATEST=$(curl -s https://api.github.com/repos/charmbracelet/glow/releases/latest | grep "browser_download_url.*_amd64.deb" | cut -d '"' -f 4)
if [ -n "$GLOW_LATEST" ]; then
    wget -qO /tmp/glow.deb "$GLOW_LATEST"
    sudo dpkg -i /tmp/glow.deb || sudo apt-get install -f -y
    rm -f /tmp/glow.deb
fi

# Fastfetch (via official GitHub deb release)
echo -e "  -> Installing Fastfetch..."
FASTFETCH_LATEST=$(curl -s https://api.github.com/repos/fastfetch-cli/fastfetch/releases/latest | grep "browser_download_url.*linux-amd64.deb" | cut -d '"' -f 4)
if [ -n "$FASTFETCH_LATEST" ]; then
    wget -qO /tmp/fastfetch.deb "$FASTFETCH_LATEST"
    sudo dpkg -i /tmp/fastfetch.deb || sudo apt-get install -f -y
    rm -f /tmp/fastfetch.deb
fi

# Bottom (btm - graphical process monitor)
echo -e "  -> Installing Bottom (btm)..."
BTM_DEB=$(curl -s https://api.github.com/repos/ClementTsang/bottom/releases/latest | grep "browser_download_url.*bottom_.*_amd64.deb" | cut -d '"' -f 4)
if [ -n "$BTM_DEB" ]; then
    wget -qO /tmp/bottom.deb "$BTM_DEB"
    sudo dpkg -i /tmp/bottom.deb || sudo apt-get install -f -y
    rm -f /tmp/bottom.deb
fi

# Step 6: Shell configuration (Oh My Zsh & Custom Plugins)
echo -e "\n${YELLOW}[6/11] Setting up Oh My Zsh and plugins...${NC}"
export NVM_DIR="$HOME/.nvm"
if [ ! -d "$NVM_DIR" ]; then
    echo -e "  -> Installing Node Version Manager (NVM)..."
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
fi

if [ ! -d "$HOME/.oh-my-zsh" ]; then
    echo -e "  -> Installing Oh My Zsh (unattended)..."
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi

ZSH_CUSTOM=${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}
[ ! -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ] && git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
[ ! -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ] && git clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
[ ! -d "$ZSH_CUSTOM/plugins/fzf-tab" ] && git clone https://github.com/Aloxaf/fzf-tab "$ZSH_CUSTOM/plugins/fzf-tab"
chmod -R g-w,o-w "$ZSH_CUSTOM/plugins" 2>/dev/null || true
chown -R "$USER:$USER" "$ZSH_CUSTOM/plugins" 2>/dev/null || true

# Step 7: Core Infrastructure & Services (Docker, Podman, Cockpit, Tailscale)
echo -e "\n${YELLOW}[7/11] Setting up infrastructure & container services...${NC}"

# Docker
echo -e "  -> Installing Docker Engine..."
if ! command -v docker >/dev/null 2>&1; then
    curl -fsSL https://get.docker.com | sudo sh
fi
sudo usermod -aG docker "$USER"
sudo systemctl enable --now docker.service docker.socket

# Podman
echo -e "  -> Setting up Podman & user socket..."
sudo apt install -y podman
sudo loginctl enable-linger "$USER"
systemctl --user enable --now podman.socket || true

# Cockpit Web Console
echo -e "  -> Installing Cockpit Web Management..."
sudo apt install -y cockpit cockpit-networkmanager cockpit-packagekit cockpit-storaged cockpit-podman
sudo systemctl enable --now cockpit.socket

# Tailscale
echo -e "  -> Installing Tailscale..."
if ! command -v tailscale >/dev/null 2>&1; then
    curl -fsSL https://tailscale.com/install.sh | sh
fi
sudo systemctl enable --now tailscaled

# Cloudflared (via official Cloudflare APT repo so it stays updated via apt)
echo -e "  -> Installing Cloudflared..."
if ! command -v cloudflared >/dev/null 2>&1; then
    sudo mkdir -p --mode=0755 /usr/share/keyrings
    curl -fsSL https://pkg.cloudflare.com/cloudflare-public-v2.gpg | sudo tee /usr/share/keyrings/cloudflare-public-v2.gpg >/dev/null
    echo 'deb [signed-by=/usr/share/keyrings/cloudflare-public-v2.gpg] https://pkg.cloudflare.com/cloudflared any main' | sudo tee /etc/apt/sources.list.d/cloudflared.list >/dev/null
    sudo apt-get update && sudo apt-get install -y cloudflared
fi

# Step 8: Laptop Server Optimizations (Lid Close Ignore, Anti-Sleep, Debloat & RAM/SSD)
echo -e "\n${YELLOW}[8/11] Applying Laptop Server Optimizations & DietPi-style Debloat...${NC}"
sudo mkdir -p /etc/systemd/logind.conf.d
sudo tee /etc/systemd/logind.conf.d/lid.conf > /dev/null << 'EOF'
[Login]
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
EOF
sudo systemctl restart systemd-logind || true

# Mask sleep and suspend targets so the server never sleeps
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target

# Debloat unused desktop/hardware services safely
for svc in bluetooth.service cups.service ModemManager.service rsyslog.service; do
    if systemctl list-unit-files | grep -q "^$svc"; then
        sudo systemctl disable --now "$svc" 2>/dev/null || true
    fi
done

# Purge bloatware packages often included by Debian standard utilities (safe for headless server)
sudo apt purge -y \
    man-db info doc-debian installation-report reportbug \
    popularity-contest apt-listchanges rsyslog exim4* \
    dictionaries-common ispell wamerican \
    avahi-daemon rpcbind nfs-common 2>/dev/null || true
sudo apt autoremove --purge -y
sudo apt clean

# Reduce virtual consoles to 2 (tty1-tty2)
sudo tee /etc/systemd/logind.conf.d/tty.conf > /dev/null << 'EOF'
[Login]
NAutoVTs=2
ReserveVT=2
EOF

# Limit systemd journal size to save disk/SSD wear
sudo mkdir -p /etc/systemd/journald.conf.d
sudo tee /etc/systemd/journald.conf.d/size.conf > /dev/null << 'EOF'
[Journal]
SystemMaxUse=50M
RuntimeMaxUse=30M
EOF
sudo systemctl restart systemd-journald || true

# Prefer RAM over swap (lower swappiness)
echo "vm.swappiness=10" | sudo tee /etc/sysctl.d/99-swappiness.conf > /dev/null
sudo sysctl -p /etc/sysctl.d/99-swappiness.conf >/dev/null 2>&1 || true

# Setup ZRAM 1:1 (compressed RAM swap)
echo "  -> Configuring ZRAM (1:1 with zstd)..."
sudo apt install -y systemd-zram-generator
sudo tee /etc/systemd/zram-generator.conf > /dev/null << 'EOF'
[zram0]
zram-size = ram
compression-algorithm = zstd
EOF
sudo systemctl daemon-reload
sudo systemctl start /dev/zram0 2>/dev/null || true
sudo systemctl enable --now earlyoom 2>/dev/null || true

# Battery Charge Threshold (80% max to prevent battery swelling 24/7)
if [ -f /sys/class/power_supply/BAT0/charge_control_end_threshold ]; then
    echo "  -> Setting Battery Charge Threshold to 80%..."
    sudo tee /etc/systemd/system/battery-threshold.service > /dev/null << 'EOF'
[Unit]
Description=Set battery charge threshold to 80%
After=multi-user.target

[Service]
Type=oneshot
ExecStart=/bin/sh -c 'echo 80 > /sys/class/power_supply/BAT0/charge_control_end_threshold'

[Install]
WantedBy=multi-user.target
EOF
    sudo systemctl enable --now battery-threshold.service 2>/dev/null || true
fi

# Step 9: Additional CLI Tools (Lazydocker, UV, Mise, Dokploy)
echo -e "\n${YELLOW}[9/11] Installing developer utilities & deployment platforms...${NC}"

# Lazydocker
echo -e "  -> Installing Lazydocker..."
curl -fsSL https://raw.githubusercontent.com/jesseduffield/lazydocker/master/scripts/install_update_linux.sh | sudo DIR="/usr/local/bin" bash

# uv (Python package manager)
echo -e "  -> Installing uv..."
curl -LsSf https://astral.sh/uv/install.sh | sh

# mise (polyglot runtime manager)
echo -e "  -> Installing mise..."
curl -fsSL https://mise.run | sh

# Step 10: Finalizing Shell & Dotfiles Symlinks via GNU Stow
echo -e "\n${YELLOW}[10/11] Applying Dotfiles with GNU Stow and setting default shell...${NC}"
sudo chsh -s "$(which zsh)" "$USER"

mkdir -p "$HOME/.config/fastfetch"
rm -f "$HOME/.zshrc" "$HOME/.tmux.conf"
cd "$HOME/dotfiles"
stow -R zsh tmux fastfetch

# Step 11: Post-Installation Health Check & Verification
export PATH="$HOME/.local/bin:$PATH"
echo -e "\n${YELLOW}[11/11] Running post-installation verification check...${NC}"
echo -e "${CYAN}============================================================${NC}"
echo -e "${CYAN} System Health Check & Verification${NC}"
echo -e "${CYAN}============================================================${NC}"

FAILED_CHECKS=0

check_cmd() {
    local name="$1"
    local cmd="$2"
    local ver_flag="${3:---version}"
    if command -v "$cmd" >/dev/null 2>&1; then
        local ver
        ver=$($cmd $ver_flag 2>&1 | head -n 1 | tr -s ' ')
        printf "  %-36s ${GREEN}[  OK  ]${NC} (%s)\n" "$name" "$ver"
    else
        printf "  %-36s ${RED}[FAILED]${NC} (command not found: %s)\n" "$name" "$cmd"
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
    fi
}

check_service() {
    local name="$1"
    local unit="$2"
    if systemctl is-active --quiet "$unit"; then
        printf "  %-36s ${GREEN}[  OK  ]${NC} (active)\n" "$name"
    else
        printf "  %-36s ${RED}[FAILED]${NC} (inactive or failed: %s)\n" "$name" "$unit"
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
    fi
}

check_port() {
    local name="$1"
    local port="$2"
    if ss -tulpn 2>/dev/null | grep -q ":$port "; then
        printf "  %-36s ${GREEN}[  OK  ]${NC} (listening on :%s)\n" "$name" "$port"
    else
        printf "  %-36s ${RED}[FAILED]${NC} (port :%s not active)\n" "$name" "$port"
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
    fi
}

echo ""
echo -e "${BOLD}--- [1/6] Core Utilities & Shell ---${NC}"
check_cmd "Zsh Shell" "zsh"
check_cmd "Tmux Terminal Multiplexer" "tmux" "-V"
check_cmd "Fastfetch System Info" "fastfetch"
check_cmd "Micro Text Editor" "micro"
check_cmd "LF File Manager" "lf"
check_cmd "Zoxide Directory Jumper" "zoxide"
check_cmd "Glow Markdown Viewer" "glow"
check_cmd "Htop Process Monitor" "htop"
check_cmd "Btop Resource Monitor" "btop"
check_cmd "Bottom (btm) Monitor" "btm"

echo ""
echo -e "${BOLD}--- [2/6] Clipboard Tools (Micro Editor) ---${NC}"
check_cmd "Xclip Clipboard" "xclip" "-version"
check_cmd "Xsel Clipboard" "xsel" "--version"

echo ""
echo -e "${BOLD}--- [3/6] Development Tooling ---${NC}"
check_cmd "UV Python Tool" "uv"
check_cmd "Mise Version Manager" "mise"
if [ -s "$HOME/.nvm/nvm.sh" ]; then
    printf "  %-36s ${GREEN}[  OK  ]${NC} (NVM directory ready)\n" "Node Version Manager (NVM)"
else
    printf "  %-36s ${RED}[FAILED]${NC} (NVM not found)\n" "Node Version Manager (NVM)"
    FAILED_CHECKS=$((FAILED_CHECKS + 1))
fi

echo ""
echo -e "${BOLD}--- [4/6] Infrastructure & Container Services ---${NC}"
check_cmd "Docker CLI" "docker"
check_service "Docker Daemon" "docker.service"
check_cmd "Podman Engine" "podman"
check_service "Tailscale Daemon" "tailscaled"
check_cmd "Cloudflared CLI" "cloudflared"
check_service "EarlyOOM Daemon" "earlyoom"
check_cmd "Lazydocker TUI" "lazydocker" "version"
check_service "Cockpit Socket" "cockpit.socket"
check_port "Cockpit Web Console" "9090"

echo ""
echo -e "${BOLD}--- [5/6] Laptop Server & Power Optimizations ---${NC}"
if [ -f /etc/systemd/logind.conf.d/lid.conf ]; then
    printf "  %-36s ${GREEN}[  OK  ]${NC} (HandleLidSwitch=ignore)\n" "Lid Close Ignore Policy"
else
    printf "  %-36s ${RED}[FAILED]${NC} (lid.conf missing)\n" "Lid Close Ignore Policy"
    FAILED_CHECKS=$((FAILED_CHECKS + 1))
fi

if [ "$(systemctl is-enabled sleep.target 2>/dev/null)" = "masked" ]; then
    printf "  %-36s ${GREEN}[  OK  ]${NC} (sleep targets masked)\n" "Anti-Sleep Enforcement"
else
    printf "  %-36s ${RED}[FAILED]${NC} (sleep targets unmasked)\n" "Anti-Sleep Enforcement"
    FAILED_CHECKS=$((FAILED_CHECKS + 1))
fi

echo ""
echo -e "${BOLD}--- [6/6] Dotfiles & Shell Environment ---${NC}"
[ -L "$HOME/.zshrc" ] && printf "  %-36s ${GREEN}[  OK  ]${NC} (symlinked)\n" "ZSH Config (.zshrc)" || { printf "  %-36s ${RED}[FAILED]${NC}\n" "ZSH Config (.zshrc)"; FAILED_CHECKS=$((FAILED_CHECKS + 1)); }
[ -L "$HOME/.tmux.conf" ] && printf "  %-36s ${GREEN}[  OK  ]${NC} (symlinked)\n" "Tmux Config (.tmux.conf)" || { printf "  %-36s ${RED}[FAILED]${NC}\n" "Tmux Config (.tmux.conf)"; FAILED_CHECKS=$((FAILED_CHECKS + 1)); }
[ -L "$HOME/.config/fastfetch/mini.jsonc" ] && printf "  %-36s ${GREEN}[  OK  ]${NC} (symlinked)\n" "Fastfetch Mini Config" || { printf "  %-36s ${RED}[FAILED]${NC}\n" "Fastfetch Mini Config"; FAILED_CHECKS=$((FAILED_CHECKS + 1)); }
[ "$(getent passwd "$USER" | cut -d: -f7)" = "$(which zsh)" ] && printf "  %-36s ${GREEN}[  OK  ]${NC} (default is %s)\n" "Default Shell" "$(which zsh)" || { printf "  %-36s ${RED}[FAILED]${NC}\n" "Default Shell"; FAILED_CHECKS=$((FAILED_CHECKS + 1)); }

echo ""
echo -e "${CYAN}============================================================${NC}"
if [ "$FAILED_CHECKS" -eq 0 ]; then
    echo -e "${GREEN}${BOLD} [SUCCESS] All components verified successfully!${NC}"
    echo -e "${CYAN}============================================================${NC}"
    echo ""
    echo -e "${BOLD}Service Dashboard & Access Information:${NC}"
    echo -e "  * Cockpit Web UI:     https://<your-server-ip>:9090 (HTTPS required)"
    echo -e "  * Tailscale Status:   Run 'sudo tailscale up' to authenticate"
    echo -e "  * Laptop Lid Action:  Ignore (safe to close and run headless)"
    echo -e "  * Active Shell:       ZSH with Oh-My-Zsh & plugins"
    echo ""
    echo -e "Tip: Log out and log back in (or restart SSH) to activate group permissions."
else
    echo -e "${RED}${BOLD} [FAILURE] Verification completed with $FAILED_CHECKS issue(s).${NC}"
    echo -e " Please review the checklist above to fix unresolved items."
    echo -e "${CYAN}============================================================${NC}"
    exit 1
fi
