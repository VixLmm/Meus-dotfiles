#!/usr/bin/env bash
# converter-stow.sh — converte ~/dotfiles para o formato GNU Stow e liga ao ~/.config.
# Rodar UMA vez, depois de clonar o repositório em ~/dotfiles.
#
# O que faz:
#   1. Move cada pasta "pkg/" do repositório para "pkg/.config/pkg/" (commit local).
#   2. Para cada app: move ~/.config/<app> para um backup, copia essa versão (a mais nova,
#      a que você usa hoje) para dentro do repositório e cria o symlink com o Stow.
#   3. NÃO faz commit das diferenças: você revisa com "git diff" e decide.
#
# Desfazer: cd ~/dotfiles && stow -D <apps>; depois mova as pastas do backup de volta para ~/.config.
set -euo pipefail

DOTS="$HOME/dotfiles"
PKGS=(hypr kitty music-player nvim rofi wallpaper-picker waybar yazi)
BACKUP="$HOME/.dotfiles-backup/stow-$(date +%Y%m%d-%H%M%S)"

log()  { printf '\e[1;34m==>\e[0m %s\n' "$*"; }
warn() { printf '\e[1;33m!!\e[0m  %s\n' "$*"; }

cd "$DOTS"
if [[ -n "$(git status --porcelain)" ]]; then
    warn "O repositório tem mudanças não commitadas. Faça commit ou descarte antes."
    exit 1
fi
sudo pacman -S --needed --noconfirm stow rsync

# 1. Reestrutura o repositório: pkg/ -> pkg/.config/pkg/
for p in "${PKGS[@]}"; do
    if [[ ! -d "$p" ]]; then warn "'$p' não existe no repositório, pulando"; continue; fi
    if [[ -d "$p/.config" ]]; then log "$p já está no formato Stow"; continue; fi
    git mv "$p" "_tmp_$p"
    mkdir -p "$p/.config"
    git mv "_tmp_$p" "$p/.config/$p"
done

# .gitignore para backups e lixo de editor
touch .gitignore
for pat in '*.bak*' '*.save' 'obsidian/'; do
    grep -qxF "$pat" .gitignore || echo "$pat" >> .gitignore
done
git add .gitignore
git diff --cached --quiet || git commit -q -m "reestrutura para GNU Stow"
log "Estrutura convertida (commit local, ainda não enviado)"

# 2. Traz a versão atual do PC para o repositório e troca a pasta pelo symlink
mkdir -p "$BACKUP"
for p in "${PKGS[@]}"; do
    [[ -d "$p/.config/$p" ]] || continue
    src="$HOME/.config/$p"
    if [[ -L "$src" ]]; then
        log "$src já é symlink, pulando"
        continue
    fi
    if [[ -d "$src" ]]; then
        mv "$src" "$BACKUP/$p"
        rsync -a --delete --exclude='*.bak*' --exclude='*.save' "$BACKUP/$p/" "$p/.config/$p/"
    fi
    stow --target="$HOME" "$p"
    log "Linkado: ~/.config/$p -> $(readlink "$src")"
done

log "Pronto. Cópia das pastas originais em: $BACKUP"
echo
echo "Diferenças entre o que estava no GitHub e o que está no seu PC:"
git status --short
cat <<EOF

Próximos passos:
  git diff                          # revisar
  git checkout -- <arquivo>         # descartar alguma mudança que você não queira
  git add -A && git commit -m "configs atuais do PC" && git push
  hyprctl reload
EOF
