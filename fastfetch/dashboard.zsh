#!/usr/bin/env zsh

reset=$'\033[0m'
muted=$'\033[90m'
cyan=$'\033[36m'
pink=$'\033[35m'
yellow=$'\033[33m'

width=60
label_width=13

repeat_char() {
  local char=$1 count=$2 out=""
  for ((i = 0; i < count; i++)); do
    out+="$char"
  done
  print -rn -- "$out"
}

clip() {
  local text=$1 max=$2
  if (( ${#text} > max )); then
    print -r -- "${text[1,$((max - 1))]}…"
  else
    print -r -- "$text"
  fi
}

pad_right() {
  local text=$1 max=$2
  text=$(clip "$text" "$max")
  print -rn -- "$text"
  repeat_char " " $((max - ${#text}))
}

box_top() {
  local title=$1 color=$2
  print -rn -- "${muted}╭─ ${color}${title} ${muted}"
  repeat_char "─" $((width - ${#title} - 5))
  print -r -- "╮${reset}"
}

box_mid() {
  local title=$1 color=$2
  print -rn -- "${muted}├─ ${color}${title} ${muted}"
  repeat_char "─" $((width - ${#title} - 5))
  print -r -- "┤${reset}"
}

box_bottom() {
  print -rn -- "${muted}╰"
  repeat_char "─" $((width - 2))
  print -r -- "╯${reset}"
}

row() {
  local color=$1 label=$2 value=$3
  local value_width=$((width - label_width - 6))

  value=$(clip "$value" "$value_width")
  print -rn -- "${muted}│  ${color}"
  pad_right "$label" "$label_width"
  print -rn -- "${reset}  "
  pad_right "$value" "$value_width"
  print -r -- "${muted}│${reset}"
}

bar() {
  local pct=$1 used=$2 total=$3
  local filled=$((pct * 12 / 100))
  local empty=$((12 - filled))
  local graph=""

  graph+="[ "
  for ((i = 0; i < filled; i++)); do graph+="━"; done
  for ((i = 0; i < empty; i++)); do graph+="─"; done
  graph+=" ]"

  print -r -- "$graph ${pct}%  ${used} / ${total}"
}

os_name=$(awk -F= '/^PRETTY_NAME=/{gsub(/"/, "", $2); print $2}' /etc/os-release 2>/dev/null)
[[ -z "$os_name" ]] && os_name="Arch Linux"
kernel=$(uname -r)
packages=$(pacman -Qq 2>/dev/null | wc -l | tr -d ' ')
uptime_text=$(uptime -p 2>/dev/null | sed 's/^up //')
host=$(cat /sys/class/dmi/id/product_version 2>/dev/null)
cpu=$(sed -n 's/^model name[[:space:]]*:[[:space:]]*//p' /proc/cpuinfo 2>/dev/null | head -1 | sed 's/  */ /g')
[[ -z "$cpu" ]] && cpu=$(lscpu 2>/dev/null | sed -n 's/^Model name:[[:space:]]*//p' | sed 's/  */ /g')
cpu=${cpu/AMD /}
gpu=$(lspci 2>/dev/null | sed -n 's/.*VGA compatible controller: //p; s/.*3D controller: //p; s/.*Display controller: //p' | head -1)
gpu=$(print -r -- "$gpu" | sed 's/Advanced Micro Devices, Inc. \[AMD\/ATI\] //; s/Krackan \[//; s/\].*//')

mem_used=$(awk '/MemTotal|MemAvailable/ {m[$1]=$2} END {printf "%.1fG", (m["MemTotal:"]-m["MemAvailable:"])/1024/1024}' /proc/meminfo)
mem_total=$(awk '/MemTotal/ {printf "%.1fG", $2/1024/1024}' /proc/meminfo)
mem_pct=$(awk '/MemTotal|MemAvailable/ {m[$1]=$2} END {printf "%d", 100*(m["MemTotal:"]-m["MemAvailable:"])/m["MemTotal:"]}' /proc/meminfo)

disk_free=$(df -h / 2>/dev/null | awk 'NR==2 {print $4}')
disk_pct=$(df / 2>/dev/null | awk 'NR==2 {gsub("%", "", $5); print $5}')
battery_capacity=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1)
battery_status=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -1)

de="KDE Plasma $(pacman -Q plasma-desktop 2>/dev/null | awk '{split($2, v, "-"); print v[1]}')"
session_type="${XDG_SESSION_TYPE:-wayland}"
wm="KWin (${session_type[1]:u}${session_type[2,-1]})"
terminal=$(kitty --version 2>/dev/null | awk '{print $1 " " $2}')
shell_name="${SHELL:t}"

render_all() {
  box_top "SYSTEM" "$cyan"
  row "$cyan" "  OS" "$os_name"
  row "$cyan" "  Kernel" "$kernel"
  row "$cyan" "󰏖  Pkgs" "$packages pacman"
  row "$cyan" "󰅐  Up" "$uptime_text"
  box_mid "HARDWARE" "$pink"
  row "$pink" "󰌢  Host" "$host"
  row "$pink" "  CPU" "$cpu"
  row "$pink" "󰾲  GPU" "$gpu"
  row "$pink" "  RAM" "$(bar "$mem_pct" "$mem_used" "$mem_total")"
  row "$pink" "  Disk" "[ ━━━───────── ] ${disk_pct}%  ${disk_free} free"
  row "$pink" "  Batt" "${battery_capacity}%  ${battery_status}"
  box_mid "SESSION" "$yellow"
  row "$yellow" "󰇄  DE" "$de"
  row "$yellow" "  WM" "$wm"
  row "$yellow" "  Term" "$terminal"
  row "$yellow" "  Shell" "$shell_name"
  box_bottom
}

if [[ -n "$1" ]]; then
  render_all | sed -n "${1}p"
else
  render_all
fi
