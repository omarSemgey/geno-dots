#!/usr/bin/env bash
# geno-dots installer for Arch Linux.  Usage: ./install.sh [--asus] [--no-deps]
set -euo pipefail

src="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
config="${XDG_CONFIG_HOME:-$HOME/.config}"
dest="$config/quickshell"
asus=0
deps=1

for arg in "$@"; do
  case "$arg" in
    --asus) asus=1 ;;
    --no-deps) deps=0 ;;
    *) echo "Usage: ./install.sh [--asus] [--no-deps]"; exit 1 ;;
  esac
done

step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }

(( EUID != 0 )) || { echo "Run this as your normal user, not root." >&2; exit 1; }
command -v pacman >/dev/null || { echo "This installer is for Arch Linux." >&2; exit 1; }

packages=(
  # shell and compositor
  hyprland quickshell qt6-declarative qt6-multimedia qt6-svg qt6-5compat qt6-imageformats
  # fonts and theming
  inter-font ttf-material-design-icons-git matugen awww imagemagick python python-pillow
  # audio and media
  pipewire pipewire-pulse wireplumber libpulse pamixer playerctl mpv ffmpeg cava wf-recorder
  # network and devices
  networkmanager nm-connection-editor bluez bluez-utils blueman kdeconnect sshfs curl iproute2 iputils
  # clipboard, capture, QR
  wl-clipboard cliphist grim slurp hyprpicker qrencode zbar
  # utilities
  jq fd aspell aspell-en libnotify xdg-utils brightnessctl lm_sensors ydotool python-evdev kitty zsh dbus grimblast-git glib2
)
(( asus )) && packages+=(asusctl)

if (( deps )); then
  helper="$(command -v paru || command -v yay || true)"
  if [[ -z "$helper" ]]; then
    step "Installing yay (AUR helper)"
    sudo pacman -S --needed --noconfirm base-devel git
    build="$(mktemp -d)"
    git clone https://aur.archlinux.org/yay-bin.git "$build/yay-bin"
    (cd "$build/yay-bin" && makepkg -si --noconfirm)
    rm -rf "$build"
    helper="$(command -v yay)"
  fi
  step "Installing packages"
  "$helper" -S --needed "${packages[@]}"
fi

if [[ "$src" != "$(readlink -f "$dest" 2>/dev/null || true)" ]]; then
  step "Copying the shell to $dest"
  if [[ -e "$dest" ]]; then
    backup="$dest.backup-$(date +%Y%m%d-%H%M%S)"
    mv "$dest" "$backup"
    echo "Existing config moved to $backup"
  fi
  mkdir -p "$dest"
  cp -a "$src/." "$dest/"
  # Machine-specific defaults (only in the installed copy)
  for f in "$dest/config/paths.json" "$dest/config/user.json"; do
    sed -i -e "s#/etc/nixos/home/hyprland/config/keybinds.lua#$config/hypr/geno-dots.lua#g" -e 's#nvidia_wmi_ec_backlight##g' -e "s#zen -P 'Default User'#xdg-open#g" "$f"
  done
fi

step "Installing scripts to /usr/local/bin"
for script in "$src"/scripts/*; do
  case "$script" in
    *.sh|*/generate-user-schema.py|*/test-user-config.mjs) continue ;;
  esac
  sudo install -Dm755 "$script" "/usr/local/bin/$(basename "$script")"
done

step "Setting up Matugen"
template="$config/matugen/templates/quickshell-colors.json"
matugen_config="$config/matugen/config.toml"
stamp="$(date +%Y%m%d-%H%M%S)"
mkdir -p "$config/matugen/templates"
[[ -f "$template" ]] && ! cmp -s "$src/matugen/templates/quickshell-colors.json" "$template" && cp "$template" "$template.backup-$stamp"
cp "$src/matugen/templates/quickshell-colors.json" "$template"

if [[ ! -f "$matugen_config" ]]; then
  cp "$src/matugen/config.toml" "$matugen_config"
elif ! grep -q 'quickshell-colors\.json' "$matugen_config"; then
  cp "$matugen_config" "$matugen_config.backup-$stamp"
  printf '\n[templates.geno_dots]\ninput_path = "%s"\noutput_path = "%s"\n' "$template" "$dest/config/colors.json" >> "$matugen_config"
  echo "Added the geno-dots template to $matugen_config"
fi

step "Creating folders and enabling services"
mkdir -p "$HOME/Pictures/wallpapers" "$HOME/Music" "$HOME/Videos/wf-recorder" "$config/systemd/user" "$config/hypr"
cp "$src/systemd/playerctl-last-watcher.service" "$config/systemd/user/"
[[ -f "$config/hypr/geno-dots.lua" ]] || cp "$src/hypr/geno-dots.lua" "$config/hypr/"
systemctl --user daemon-reload || true
systemctl --user enable --now playerctl-last-watcher.service || echo "Enable playerctl-last-watcher after logging in."
systemctl --user enable --now ydotool.service || echo "Enable ydotool after logging in."
sudo systemctl enable --now bluetooth.service || true

step "Done"
cat <<MSG
1. Add require("geno-dots") to $config/hypr/hyprland.lua, then log in to Hyprland again.
2. Put wallpapers in ~/Pictures/wallpapers.
3. If NetworkManager isn't managing your network yet: sudo systemctl enable --now NetworkManager
MSG
