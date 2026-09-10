# ==========================================
# ZSH CONFIG: PASTEL MINT (BARE-METAL MINT)
# ==========================================

# --- PATH & ENV ---
# Ditambahkan path khusus mise agar command 'mise' langsung aktif global
export PATH="$HOME/.local/share/mise/bin:$HOME/.local/bin:/home/linuxbrew/.linuxbrew/bin:$PATH"
export EDITOR='micro'
export VISUAL='micro'

# --- OH MY ZSH CORE ---
export ZSH="$HOME/.oh-my-zsh"

# Theme: Custom Mint Pastel Git Info
autoload -Uz vcs_info
precmd() { vcs_info }
zstyle ':vcs_info:git:*' formats '%F{150}[%b]%f '

# Fix Terminal Terminology
if [[ -z "$TMUX" ]]; then
  export TERM=xterm-256color
else
  export TERM=screen-256color
fi

# --- OS BADGE DETECTION ---
OS_BADGE="%F{150}[ Mint]%f"

# Custom Prompt Hijau Mint (Bento Style)
PROMPT='
%F{150}╭─%f %F{121}%n%f%F{255}@%f%F{121}%m%f ${OS_BADGE} %F{153}%~%f ${vcs_info_msg_0_}%F{244}%t%f
%F{150}╰─%f %B$%b '

# --- PLUGINS ---
plugins=(
    git 
    zsh-autosuggestions 
    fzf 
    fzf-tab 
    zsh-syntax-highlighting
)

# Load Oh My Zsh
source $ZSH/oh-my-zsh.sh

# --- FZF CONFIG (HOST ONLY) ---
if [ -f /usr/share/doc/fzf/examples/key-bindings.zsh ]; then
    source /usr/share/doc/fzf/examples/key-bindings.zsh
    source /usr/share/doc/fzf/examples/completion.zsh
fi

# Tema FZF Catppuccin Blend
export FZF_DEFAULT_OPTS='--color=bg+:#313244,bg:#1e1e2e,spinner:#a6e3a1,hl:#f38ba8 --color=fg:#cdd6f4,header:#a6e3a1,info:#89b4fa,pointer:#a6e3a1 --color=marker:#a6e3a1,fg+:#cdd6f4,prompt:#a6e3a1,hl+:#a6e3a1'

# --- TOOL INITIALIZATION ---
# Sekarang 'mise activate' bakal jalan dengan aman
if command -v mise >/dev/null 2>&1; then eval "$(mise activate zsh)"; fi

# --- FUNCTIONS ---
checkport() { sudo lsof -i :"$1" }

lfcd() {
    tmp="$(mktemp)"
    lf -last-dir-path="$tmp" "$@"
    if [ -f "$tmp" ]; then
        dir="$(cat "$tmp")"
        rm -f "$tmp"
        if [ -d "$dir" ] && [ "$dir" != "$(pwd)" ]; then
            cd "$dir"
        fi
    fi
}

# --- ALIASES (Sat-Set Mode) ---
alias z="zoxide"
alias lf="lfcd"
alias m="micro"
alias b="btop"
alias ..="cd .."
alias ls="ls --color=auto"
alias grep="grep --color=auto"
alias ff="fastfetch"

# Tmux Power Aliases
alias t="tmux"
alias tl="tmux ls"
alias ta="tmux attach-session -t"
alias ts="tmux new-session -s"
alias tkill="tmux kill-session -t"
alias tkillall="tmux kill-server"
alias treload="tmux source-file ~/.tmux.conf && echo 'Tmux Config Reloaded!'"
alias gui='sudo systemctl start lightdm'
alias lzd='lazydocker'

# Networking & Monitoring
alias ports="sudo ss -tulpn | grep LISTEN"
alias myip="echo 'Lokal: ' && hostname -I && echo 'Publik: ' && curl -s https://ifconfig.me && echo ''"
alias scan="nmap -v -A localhost"

# --- SYSTEM UPDATE ALIAS ---
alias update="sudo apt update && sudo apt upgrade -y"

# --- HISTORY SETTINGS ---
HISTSIZE=10000
SAVEHIST=10000
HISTFILE=~/.zsh_history

bindkey '^[[A' up-line-or-search
bindkey '^[[B' down-line-or-search

eval "$(zoxide init zsh)"

# --- AUTO-START FASTFETCH MINI ---
# Hanya jalan di terminal interaktif (bukan pas nge-run script)
if [[ -o interactive ]]; then
    fastfetch -c mini.jsonc
    echo "" # Kasih spasi satu baris biar gak nempel ke prompt
fi

# Added by Antigravity CLI installer
export PATH="/home/pixy/.local/bin:$PATH"

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# Agy CLI Helper to view markdown files using glow
function agy-show() {
  local brain_dir="$HOME/.gemini/antigravity-cli/brain"
  if [ ! -d "$brain_dir" ]; then
    echo "Agy brain directory not found at $brain_dir"
    return 1
  fi
  local latest_conv=$(ls -td "$brain_dir"/*/ 2>/dev/null | head -n 1)
  if [ -z "$latest_conv" ]; then
    echo "No Agy conversations found."
    return 1
  fi
  local target_file="walkthrough.md"
  if [ "$1" == "plan" ] || [ "$1" == "implementation" ]; then
    target_file="implementation_plan.md"
  elif [ "$1" == "task" ] || [ "$1" == "checklist" ]; then
    target_file="task.md"
  elif [ -n "$1" ]; then
    target_file="$1"
  fi
  local full_path="${latest_conv}${target_file}"
  if [ -f "$full_path" ]; then
    glow "$full_path"
  else
    echo "File not found: $full_path"
    echo "Available files in this conversation:"
    ls -p "$latest_conv" | grep -v /
  fi
}
