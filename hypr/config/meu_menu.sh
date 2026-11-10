#!/bin/bash

# 1. Definimos as opções do menu principal
OPCOES="  Applications\n  Clipboard\n  Wallpaper\n⏻  Energy"

# 2. Mostramos as opções no Rofi e guardamos a escolha
ESCOLHA=$(echo -e "$OPCOES" | rofi -dmenu -i -p "Menu Central")

# 3. Executamos a ação de acordo com a escolha
case "$ESCOLHA" in
    "  Applications")
        # Abre o Rofi no modo padrão de aplicativos
        rofi -show drun
        ;;
    "  Clipboard")
        # Abre o nosso histórico do Cliphist
        cliphist list | rofi -dmenu -p "Clipboard" | cliphist decode | wl-copy
        ;;
    "  Wallpaper")
        # Abre a interface do Waypaper
        waypaper
        ;;
    "⏻  Energy")
        # Cria um "Sub-menu" apenas com as opções de energia
        OPCOES_ENERGIA="⏻  Desligar\n  Reiniciar\n  Bloquear\n󰍃  Logout"
        ESCOLHA_ENERGIA=$(echo -e "$OPCOES_ENERGIA" | rofi -dmenu -i -p "Energia")
        
        # Executa os comandos do sistema
        case "$ESCOLHA_ENERGIA" in
            "⏻  Desligar") systemctl poweroff ;;
            "  Reiniciar") systemctl reboot ;;
            "  Bloquear") hyprlock ;; # Tela de bloqueio oficial do Hyprland
            "󰍃  Logout") hyprctl dispatch exit ;;
        esac
        ;;
esac
