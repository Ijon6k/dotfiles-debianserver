#!/bin/bash
set -e

echo "Memulai instalasi Home Server Debian..."

# Update dan Upgrade system awal
sudo apt update && sudo apt upgrade -y

# Pastikan git sudah terinstal untuk proses clone
sudo apt install -y git

# Clone repository jika belum ada
if [ ! -d "$HOME/dotfiles" ]; then
    echo "Cloning dotfiles repository..."
    git clone https://github.com/Ijon6k/dotfiles-debianserver.git "$HOME/dotfiles"
fi

# Instal dependencies utama dari APT
echo "Menginstal paket esensial..."
sudo apt install -y curl wget git stow zsh tmux htop fzf nmap btop unzip lsof ssh

# Instal micro editor
echo "Menginstal Micro editor..."
curl https://getmic.ro | sudo bash
sudo mv micro /usr/local/bin/

# Instal lf (Terminal File Manager)
echo "Menginstal lf..."
curl -sL https://github.com/gokcehan/lf/releases/latest/download/lf-linux-amd64.tar.gz | tar -xz
sudo mv lf /usr/local/bin/

# Instal zoxide (cd alternative)
echo "Menginstal zoxide..."
curl -sS https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | bash

# Instal glow (markdown reader untuk agy-show)
echo "Menginstal glow..."
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://repo.charm.sh/apt/gpg.key | sudo gpg --dearmor -o /etc/apt/keyrings/charm.gpg || true
echo "deb [signed-by=/etc/apt/keyrings/charm.gpg] https://repo.charm.sh/apt/ * *" | sudo tee /etc/apt/sources.list.d/charm.list
sudo apt update && sudo apt install -y glow

# Instal Fastfetch
echo "Menginstal Fastfetch..."
FASTFETCH_LATEST=$(curl -s https://api.github.com/repos/fastfetch-cli/fastfetch/releases/latest | grep "browser_download_url.*linux-amd64.deb" | cut -d '"' -f 4)
wget -O fastfetch.deb "$FASTFETCH_LATEST"
sudo dpkg -i fastfetch.deb || sudo apt-get install -f -y
rm fastfetch.deb

# Instal Node Version Manager (NVM)
echo "Menginstal NVM..."
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash

# Instal Oh My Zsh (Unattended)
echo "Menginstal Oh My Zsh..."
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi

# Instal ZSH Plugins (zsh-autosuggestions, zsh-syntax-highlighting, fzf-tab)
echo "Menginstal ZSH Plugins..."
ZSH_CUSTOM=${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}
[ ! -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ] && git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
[ ! -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ] && git clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
[ ! -d "$ZSH_CUSTOM/plugins/fzf-tab" ] && git clone https://github.com/Aloxaf/fzf-tab "$ZSH_CUSTOM/plugins/fzf-tab"

# ==========================================
# SETUP INFRASTRUKTUR & SYSTEM (Docker, Podman, Tailscale, Cockpit)
# ==========================================

# Instal Docker & Setup Socket + Rootless Group
echo "Menginstal Docker..."
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER
sudo systemctl enable --now docker.service docker.socket

# Instal Podman & Setup User Socket
echo "Menginstal Podman..."
sudo apt install -y podman
sudo loginctl enable-linger $USER
systemctl --user enable --now podman.socket

# Instal Cockpit dan plugins tambahannya
echo "Menginstal Cockpit..."
sudo apt install -y cockpit cockpit-networkmanager cockpit-packagekit cockpit-storaged cockpit-podman
sudo systemctl enable --now cockpit.socket

# Instal Tailscale & Enable Service
echo "Menginstal Tailscale..."
curl -fsSL https://tailscale.com/install.sh | sh
sudo systemctl enable --now tailscaled

# ==========================================
# SETUP APLIKASI CLI LAINNYA
# ==========================================

# Instal Lazydocker
echo "Menginstal Lazydocker..."
DIR=${DIR:-"/usr/local/bin"}
curl -fsSL https://raw.githubusercontent.com/jesseduffield/lazydocker/master/scripts/install_update_linux.sh | sudo bash

# Instal Antigravity CLI
echo "Menginstal Antigravity CLI..."
curl -fsSL https://antigravity.google/cli/install.sh | bash

# Instal uv (Python package installer)
echo "Menginstal uv..."
curl -LsSf https://astral.sh/uv/install.sh | sh

# Instal mise (tool manager)
echo "Menginstal mise..."
curl -fsSL https://mise.run | sh

# Instal Dokploy
echo "Menginstal Dokploy..."
sudo curl -sSL https://dokploy.com/install.sh | sudo sh

# ==========================================
# PENYELESAIAN (SHELL & DOTFILES)
# ==========================================

# Jadikan ZSH sebagai default shell
echo "Mengubah default shell ke zsh..."
sudo chsh -s $(which zsh) $USER

# Proses GNU Stow untuk me-link dotfiles (memastikan .zshrc bawaan OMZ dihapus sebelum symlink)
echo "Menerapkan konfigurasi Dotfiles..."
rm -f ~/.zshrc ~/.tmux.conf
cd ~/dotfiles
stow zsh tmux fastfetch

echo "==========================================="
echo "Setup OS Debian Server Selesai!"
echo ""
echo "Perhatian:"
echo "- Docker sudah dikonfigurasi agar bisa digunakan tanpa sudo."
echo "- Socket Docker dan Podman sudah berjalan otomatis."
echo "- Cockpit (Web UI) bisa diakses di port 9090."
echo "- Silakan jalankan 'sudo tailscale up' untuk login ke jaringan Tailscale."
echo "- Silakan logout (exit) lalu login kembali (SSH) untuk menerapkan semua perubahan permission (Docker & ZSH)!"
echo "==========================================="
