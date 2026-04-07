#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

log()  { printf '%s\n' "$*"; }
warn() { printf 'WARN: %s\n' "$*" >&2; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Arjun's Alpine installer

Usage:
  ./install.sh [options]

Options:
  --no-packages     Skip package installation
  --no-sddm         Skip SDDM enable/config
  --no-theme        Skip installing the custom SDDM theme
  --no-backup       Skip backing up existing ~/.config entries
  --wallpaper PATH  Copy wallpaper to ~/.config/hypr/wallpapers/anime-dark.jpg
  -h, --help        Show this help
EOF
}

INSTALL_PACKAGES=1
SETUP_SDDM=1
INSTALL_THEME=1
BACKUP=1
WALLPAPER=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-packages) INSTALL_PACKAGES=0; shift ;;
    --no-sddm) SETUP_SDDM=0; shift ;;
    --no-theme) INSTALL_THEME=0; shift ;;
    --no-backup) BACKUP=0; shift ;;
    --wallpaper) WALLPAPER="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown option: $1" ;;
  esac
done

install_packages_pacman() {
  local pkgs=(
    hyprland waybar kitty rofi swww sddm
    wl-clipboard grim slurp
    brightnessctl playerctl
    pipewire wireplumber
    rsync lm_sensors
  )
  log "Using pacman..."
  sudo pacman -Syu --needed --noconfirm "${pkgs[@]}"
}

install_packages_apt() {
  local pkgs=(
    hyprland waybar kitty rofi swww sddm
    wl-clipboard grim slurp
    brightnessctl playerctl
    pipewire wireplumber
    rsync lm-sensors
  )
  log "Using apt..."
  sudo apt update
  for p in "${pkgs[@]}"; do
    if apt-cache show "$p" >/dev/null 2>&1; then
      sudo apt install -y "$p"
    else
      log "Skipping missing package: $p"
    fi
  done
}

install_packages_dnf() {
  local pkgs=(
    hyprland waybar kitty rofi swww sddm
    wl-clipboard grim slurp
    brightnessctl playerctl
    pipewire wireplumber
    rsync lm_sensors
  )
  log "Using dnf..."
  sudo dnf install -y "${pkgs[@]}" || true
}

install_packages() {
  if [[ "$INSTALL_PACKAGES" -eq 0 ]]; then
    log "Skipping package installation."
    return
  fi
  if command -v pacman >/dev/null 2>&1; then
    install_packages_pacman
  elif command -v apt >/dev/null 2>&1; then
    install_packages_apt
  elif command -v dnf >/dev/null 2>&1; then
    install_packages_dnf
  else
    warn "No supported package manager found. Install dependencies manually."
  fi
}

backup_path() {
  local path="$1"
  if [[ "$BACKUP" -eq 1 && -e "$path" ]]; then
    local ts
    ts="$(date +%Y%m%d-%H%M%S)"
    local bdir="${HOME}/.config-backups/arjuns-alpine-${ts}"
    mkdir -p "$bdir"
    cp -a "$path" "$bdir/"
    log "Backed up $(basename "$path") to $bdir"
  fi
}

copy_dir() {
  local src="$1"
  local dst="$2"
  mkdir -p "$(dirname "$dst")"
  if command -v rsync >/dev/null 2>&1; then
    rsync -a "${src}/" "${dst}/"
  else
    warn "rsync not found; falling back to cp -a"
    cp -a "${src}/." "${dst}/"
  fi
}

copy_configs() {
  local cfg_dir="${HOME}/.config"
  mkdir -p "$cfg_dir"

  backup_path "${cfg_dir}/hypr"
  backup_path "${cfg_dir}/waybar"
  backup_path "${cfg_dir}/kitty"
  backup_path "${cfg_dir}/rofi"

  copy_dir "${SCRIPT_DIR}/hypr"   "${cfg_dir}/hypr"
  copy_dir "${SCRIPT_DIR}/waybar" "${cfg_dir}/waybar"
  copy_dir "${SCRIPT_DIR}/kitty"  "${cfg_dir}/kitty"
  copy_dir "${SCRIPT_DIR}/rofi"   "${cfg_dir}/rofi"

  if [[ -n "$WALLPAPER" ]]; then
    if [[ -f "$WALLPAPER" ]]; then
      mkdir -p "${cfg_dir}/hypr/wallpapers"
      cp -a "$WALLPAPER" "${cfg_dir}/hypr/wallpapers/anime-dark.jpg"
      log "Wallpaper copied to ${cfg_dir}/hypr/wallpapers/anime-dark.jpg"
    else
      warn "Wallpaper file not found: $WALLPAPER"
    fi
  fi
}

install_sddm_theme() {
  if [[ "$INSTALL_THEME" -eq 0 ]]; then
    log "Skipping SDDM theme install."
    echo "breeze"
    return
  fi
  local theme_src="${SCRIPT_DIR}/sddm/arjuns-alpine"
  if [ -d "$theme_src" ]; then
    log "Installing SDDM theme: arjuns-alpine"
    sudo mkdir -p /usr/share/sddm/themes/arjuns-alpine
    if command -v rsync >/dev/null 2>&1; then
      sudo rsync -a "${theme_src}/" /usr/share/sddm/themes/arjuns-alpine/
    else
      warn "rsync not found; falling back to cp -a"
      sudo cp -a "${theme_src}/." /usr/share/sddm/themes/arjuns-alpine/
    fi
    echo "arjuns-alpine"
  else
    warn "Custom SDDM theme not found. Falling back to breeze."
    echo "breeze"
  fi
}

setup_display_manager() {
  if [[ "$SETUP_SDDM" -eq 0 ]]; then
    log "Skipping SDDM setup."
    return
  fi
  if command -v systemctl >/dev/null 2>&1; then
    local theme_name
    theme_name="$(install_sddm_theme)"
    log "Enabling SDDM..."
    sudo systemctl enable sddm
    log "Writing SDDM config..."
    sudo mkdir -p /etc/sddm.conf.d
    cat <<EOF | sudo tee /etc/sddm.conf.d/10-arjuns-alpine.conf >/dev/null
[Theme]
Current=${theme_name}

[General]
Session=hyprland
EOF
  else
    warn "systemctl not found; enable sddm manually."
  fi
}

main() {
  if [[ "$(uname -s 2>/dev/null || true)" != "Linux" ]]; then
    warn "This installer is intended for Linux. You can still copy configs, but package install may fail."
  fi
  log "Arjun's Alpine installer starting..."
  install_packages
  copy_configs
  setup_display_manager
  log "Done. Log out and choose Hyprland from your display manager."
}

main "$@"
