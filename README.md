# My Debian Home Server Dotfiles

Personal configuration and automated setup script for Debian-based home servers (optimized for laptops/low-RAM machines).

---

## 0. Fresh Debian Minimal Checklist (Before Running the Script)

> **User vs Root:** Always log in and run this script as a **regular user** (e.g. `<USER>`) with `sudo` privileges — **not** as `root`. Tools like Zsh, Oh-My-Zsh, Stow, NVM, and `uv` are installed into `$HOME`.

### A. Connect to Network (If Using Wi-Fi)

Debian `netinst` minimal (without a Desktop Environment) often leaves Wi-Fi `DOWN` after reboot. Run these as `root` (`su -`):

1. **Find your Wi-Fi interface name** (usually starts with `wl...`, e.g. `wlp2s0`):
   ```bash
   ip -br a
   ```
2. **Connect permanently to Wi-Fi** (so it auto-connects on every reboot):
   ```bash
   wpa_passphrase "WIFI_SSID" "WIFI_PASSWORD" > /etc/wpa.conf
   chmod 600 /etc/wpa.conf
   cat <<EOF >> /etc/network/interfaces

   allow-hotplug wlp2s0
   iface wlp2s0 inet dhcp
       wpa-conf /etc/wpa.conf
   EOF
   ifup wlp2s0
   ```
   *(Replace `wlp2s0` with your interface name from `ip -br a`. If `wpa_passphrase` is not found, plug in LAN or Android USB Tethering temporarily and run `apt update && apt install -y wpasupplicant` or `network-manager`.)*

### B. Check Local IP Address (Wi-Fi or LAN)

- **Quickest way (works for both LAN and Wi-Fi):**
  ```bash
  hostname -I
  ```
- **Detailed per-interface:**
  ```bash
  ip -br a
  ```
  - **LAN:** look at `eth0` or `enp...`
  - **Wi-Fi:** look at `wlp...` or `wlan0`

### C. Enable `sudo` & `openssh-server`

If you set a `root` password during Debian install, `sudo` is not configured for your user yet. Run as `root` (`su -`):

```bash
apt update && apt install -y sudo openssh-server curl
usermod -aG sudo <USER>
```
*(Replace `<USER>` with your username. `usermod -aG sudo` appends your user to the `sudo` group.)*

### D. Connect via SSH from Windows (PowerShell)

1. **If you reinstalled Debian and get `REMOTE HOST IDENTIFICATION HAS CHANGED!`:**
   ```powershell
   ssh-keygen -R <SERVER_IP>
   ```
2. **(Optional) Copy your Windows SSH key** so you don't need a password:
   ```powershell
   ssh-keygen -t ed25519
   type $env:USERPROFILE\.ssh\id_ed25519.pub | ssh <USER>@<SERVER_IP> "mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"
   ```
   *(Note: Use the same public key for your user; you don't need a separate key for `root`.)*
3. **Log in as your regular user:**
   ```powershell
   ssh <USER>@<SERVER_IP>
   ```

---

## 1. One-Click Install

If `curl` or `sudo` is not installed yet, run Section **0.C** as `root` (`su -`) first, then **log out and log back in** so the `sudo` group takes effect:

```bash
apt update && apt install -y sudo curl openssh-server
usermod -aG sudo <USER>
exit
```

Once logged back in via SSH as your regular user (`<USER>`), run:

```bash
curl -sL https://raw.githubusercontent.com/Ijon6k/dotfiles-debianserver/main/setup_debian.sh | bash
```

## 2. What Gets Installed?

- **Core Services:** Docker, Podman (with user socket), Tailscale, Cloudflared (APT repo), and Cockpit (Port `9090`).
- **CLI Tools:** `uv`, `mise`, `nvm`, and `lazydocker`.
- **Shell & Dotfiles:** Zsh with Oh-My-Zsh, custom aliases, plugins (`zsh-autosuggestions`, `fzf-tab`, `syntax-highlighting`), `tmux`, and `fastfetch` via GNU Stow.
- **Daily Utilities:** `fzf`, `micro`, `lf`, `zoxide`, `btop`, `nmap`, `glow`, and `fastfetch`.
- **Laptop & DietPi-style Optimizations:**
  - `HandleLidSwitch=ignore` + masked sleep/suspend targets (safe to close the lid 24/7).
  - Disables unused services (`bluetooth`, `cups`, `ModemManager`) if present.
  - Caps `systemd-journald` logs to 50MB and sets `vm.swappiness=10`.

## 3. After Installation

1. Log out and log back in (`exit`, then SSH again) to apply Zsh and Docker group permissions.
2. Run `sudo tailscale up` to connect the server to Tailscale.

### Basic Wi-Fi Management (`NetworkManager`)

Once `setup_debian.sh` finishes, `network-manager` is installed. You can manage Wi-Fi easily with:
- **Interactive TUI (easiest):** `sudo nmtui`
- **List available Wi-Fi:** `nmcli device wifi list`
- **Connect via CLI:** `sudo nmcli device wifi connect "WIFI_SSID" password "WIFI_PASSWORD"`
- **Check connection status:** `nmcli device status`

### Health Check (`doctor.sh`)

To verify your server anytime without re-running `apt upgrade`:

```bash
curl -sL https://raw.githubusercontent.com/Ijon6k/dotfiles-debianserver/main/doctor.sh | bash
```

### Cloudflare Tunnel (`cloudflared`)

`cloudflared` is installed from the official Cloudflare APT repository, so it updates automatically with `sudo apt upgrade`.

1. Open [Cloudflare Tunnels Dashboard](https://one.dash.cloudflare.com/?to=/:account/networks/tunnels) *(auto-redirects to your account's Tunnels page)*
2. Go to **Networks** → **Tunnels** → **Create a tunnel** → choose **Cloudflared**.
3. Give it a name (e.g. `myserver`), then select **Debian** (`amd64`).
4. Copy the tunnel token from the command shown in the dashboard and run it on your server:
   ```bash
   sudo cloudflared service install <YOUR_TUNNEL_TOKEN>
   ```
5. In the dashboard **Public Hostname** tab, point your domain (e.g. `app.yourdomain.com`) to your local service (e.g. `http://localhost:9090` for Cockpit or your Docker app port).

**Useful `cloudflared` commands:**
- **Check status:** `sudo systemctl status cloudflared`
- **View logs:** `sudo journalctl -u cloudflared -f`
- **Restart tunnel:** `sudo systemctl restart cloudflared`
- **Uninstall tunnel service:** `sudo cloudflared service uninstall`
