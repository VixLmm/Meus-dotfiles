#!/usr/bin/env bash
# install.sh — restaura os dotfiles num CachyOS recém-instalado.
# Uso:  git clone https://github.com/VixLmm/Meus-dotfiles.git ~/dotfiles
#       cd ~/dotfiles && ./install.sh
#
# Não apaga nada: arquivos que já existirem no PC são movidos para
# ~/.dotfiles-backup/<data>/ antes de virar symlink para o repositório.
# Pode rodar quantas vezes quiser (idempotente).
set -euo pipefail

REPO_URL="https://github.com/VixLmm/Meus-dotfiles.git"   # autenticação via "gh auth login"
DOTS="$HOME/dotfiles"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

# Pastas do repositório no formato Stow (pasta/.config/app/...). As que não existirem são puladas.
STOW_PKGS=(hypr nvim waybar music-player rofi wallpaper-picker yazi kitty bin systemd)

log()  { printf '\e[1;34m==>\e[0m %s\n' "$*"; }
warn() { printf '\e[1;33m!!\e[0m  %s\n' "$*"; }

# 1. Dependências mínimas
log "Instalando git, stow e github-cli"
sudo pacman -S --needed --noconfirm git stow github-cli

# 2. Clona ou atualiza o repositório
if [[ -d "$DOTS/.git" ]]; then
    log "Repositório já existe, atualizando"
    git -C "$DOTS" pull --ff-only
else
    log "Clonando $REPO_URL"
    git clone "$REPO_URL" "$DOTS"
fi
cd "$DOTS"

# 3. Pacotes (listas geradas no PC antigo; ver README)
if [[ -f pkglist.txt ]]; then
    log "Instalando pacotes oficiais (pkglist.txt)"
    sudo pacman -S --needed - < pkglist.txt || warn "Algum pacote falhou; confira a lista"
fi
if [[ -f aurlist.txt ]]; then
    if command -v paru >/dev/null; then
        log "Instalando pacotes do AUR (aurlist.txt)"
        paru -S --needed - < aurlist.txt || warn "Algum pacote do AUR falhou"
    else
        warn "paru não encontrado; pulei o aurlist.txt"
    fi
fi

# 3b. Configs do sistema (/etc) guardadas em etc/ do repositório (ex.: v4l2loopback da webcam)
if [[ -d etc ]]; then
    log "Copiando configs de sistema para /etc"
    while IFS= read -r -d '' f; do
        sudo install -Dm644 "$f" "/$f"
    done < <(find etc -type f -print0)
fi

# 4. Wallpapers (repositório separado, usado pelo wallpaper-picker)
WALL_DIR="$HOME/Pictures/wallpapers"
if [[ -d "$WALL_DIR/.git" ]]; then
    git -C "$WALL_DIR" pull --ff-only || warn "Não consegui atualizar os wallpapers"
else
    [[ -e "$WALL_DIR" ]] && mv "$WALL_DIR" "$WALL_DIR.bak-$(date +%s)"
    log "Clonando wallpapers"
    mkdir -p "$HOME/Pictures"
    git clone https://github.com/VixLmm/Wallpapers.git "$WALL_DIR"
fi

# 5. Backup do que conflitar + symlinks com Stow
for pkg in "${STOW_PKGS[@]}"; do
    if [[ ! -d "$pkg" ]]; then
        warn "Pulando '$pkg' (não existe no repositório)"
        continue
    fi
    while IFS= read -r -d '' f; do
        rel="${f#"$pkg"/}"
        target="$HOME/$rel"
        # Arquivo real (não symlink) no lugar? Guarda no backup.
        if [[ -e "$target" && ! -L "$target" ]]; then
            mkdir -p "$BACKUP/$(dirname "$rel")"
            mv "$target" "$BACKUP/$rel"
        fi
    done < <(find "$pkg" -type f -print0)
    log "Linkando $pkg"
    stow --restow --target="$HOME" "$pkg"
done
[[ -d "$BACKUP" ]] && log "Arquivos antigos guardados em $BACKUP"

# 6. Scripts executáveis e timer de auto-sync
[[ -d "$HOME/.local/bin" ]] && chmod +x "$HOME"/.local/bin/* 2>/dev/null || true
if [[ -f "$HOME/.config/systemd/user/dotfiles-sync.timer" ]]; then
    log "Ativando o timer de auto-sync"
    systemctl --user daemon-reload
    systemctl --user enable --now dotfiles-sync.timer
fi

log "Pronto."
cat <<EOF

Falta fazer na mão:
  - Autenticar no GitHub (o push automático precisa):  gh auth login && gh auth setup-git
  - Restaurar o que não fica no repositório:  ~/.config/swww/
  - Reiniciar a sessão do Hyprland
EOF
