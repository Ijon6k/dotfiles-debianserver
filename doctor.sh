#!/bin/bash

export PATH="$HOME/.local/bin:$PATH"

# ANSI Color Codes
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

echo -e "${CYAN}${BOLD}============================================================${NC}"
echo -e "${CYAN}${BOLD} Debian Home Server Doctor (Read-Only Health Check)${NC}"
echo -e "${CYAN}${BOLD}============================================================${NC}"

FAILED_CHECKS=0
WARN_CHECKS=0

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
    local optional="${3:-false}"
    if systemctl is-active --quiet "$unit"; then
        printf "  %-36s ${GREEN}[  OK  ]${NC} (active)\n" "$name"
    elif [ "$optional" = "true" ]; then
        printf "  %-36s ${YELLOW}[ WARN ]${NC} (not active yet: %s)\n" "$name" "$unit"
        WARN_CHECKS=$((WARN_CHECKS + 1))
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
echo -e "${BOLD}--- [1/6] System Summary ---${NC}"
printf "  %-36s %s\n" "IP Address(es)" "$(hostname -I | xargs)"
printf "  %-36s %s\n" "Memory (RAM)" "$(free -h | awk '/^Mem:/ {print $3 " used / " $2 " total (" $7 " available)"}')"
printf "  %-36s %s\n" "Swap / ZRAM" "$(free -h | awk '/^Swap:/ {print $3 " used / " $2 " total"}')"
printf "  %-36s %s\n" "Root Disk" "$(df -h / | awk 'NR==2 {print $3 " used / " $2 " total (" $5 ")"}')"
if [ -f /sys/class/power_supply/BAT0/charge_control_end_threshold ]; then
    printf "  %-36s %s%%\n" "Battery Charge Limit" "$(cat /sys/class/power_supply/BAT0/charge_control_end_threshold)"
fi

echo ""
echo -e "${BOLD}--- [2/6] Core Utilities & Shell ---${NC}"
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
check_cmd "ncdu Disk Analyzer" "ncdu" "-v"
check_cmd "NetworkManager (nmcli)" "nmcli" "-v"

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
echo -e "${BOLD}--- [4/6] Infrastructure & Services ---${NC}"
check_cmd "Docker CLI" "docker"
check_service "Docker Daemon" "docker.service"
check_cmd "Podman Engine" "podman"
check_service "Tailscale Daemon" "tailscaled"
check_cmd "Cloudflared CLI" "cloudflared"
check_service "Cloudflared Tunnel" "cloudflared.service" "true"
check_service "EarlyOOM Daemon" "earlyoom"
check_cmd "Lazydocker TUI" "lazydocker" "version"
check_service "Cockpit Socket" "cockpit.socket"
check_port "Cockpit Web Console" "9090"

echo ""
echo -e "${BOLD}--- [5/6] Laptop & Power Optimizations ---${NC}"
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

if [ -f /etc/systemd/zram-generator.conf ]; then
    printf "  %-36s ${GREEN}[  OK  ]${NC} (configured)\n" "ZRAM Generator Config"
else
    printf "  %-36s ${RED}[FAILED]${NC} (zram-generator.conf missing)\n" "ZRAM Generator Config"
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
    echo -e "${GREEN}${BOLD} [SUCCESS] Server looks healthy! ($WARN_CHECKS warning(s))${NC}"
else
    echo -e "${RED}${BOLD} [FAILURE] Found $FAILED_CHECKS issue(s) and $WARN_CHECKS warning(s).${NC}"
    exit 1
fi
echo -e "${CYAN}============================================================${NC}"
