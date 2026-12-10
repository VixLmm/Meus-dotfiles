#!/usr/bin/env bash
# Texto do módulo custom/clock da waybar: [calendário] dia-da-semana dia mês   [relógio] hora
date_str=$(date +"%a %d %b")
time=$(date +"%I:%M %p")
printf '{"text":"<span color='"'"'#89dceb'"'"'>\xef\x81\xb3</span>  %s    <span color='"'"'#89dceb'"'"'>\xf3\xb0\xa5\x94</span>  %s"}\n' "$date_str" "$time"
