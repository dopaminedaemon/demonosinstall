#!/usr/bin/env bash
set -euo pipefail

REPOS=(
  "https://github.com/dopaminedaemon/DemonOS"
  "https://github.com/dopaminedaemon/dnotify"
  "https://github.com/dopaminedaemon/ghostwm"
  "https://github.com/dopaminedaemon/dlaunch"
  "https://github.com/dopaminedaemon/xscreencopy"
  "https://github.com/dopaminedaemon/ghostlauncher"
)

sudo pacman -Syu --needed --noconfirm base-devel git

mkdir -p "$HOME/git"

for repo in "${REPOS[@]}"; do
  name="$(basename "$repo" .git)"
  target="$HOME/git/$name"
  if [ ! -d "$target/.git" ]; then
    git clone "$repo" "$target"
  else
    git -C "$target" pull --ff-only
  fi
done

DEMON_DIR="$HOME/git/DemonOS"

if [ -f "$DEMON_DIR/packages/pacman.txt" ]; then
  mapfile -t PACMAN_PKGS < <(grep -vE '^[[:space:]]*(#|$)' "$DEMON_DIR/packages/pacman.txt")
  if [ "${#PACMAN_PKGS[@]}" -gt 0 ]; then
    sudo pacman -S --needed --noconfirm "${PACMAN_PKGS[@]}"
  fi
fi

if ! command -v yay >/dev/null 2>&1; then
  TMP_YAY="$(mktemp -d)"
  git clone https://aur.archlinux.org/yay.git "$TMP_YAY/yay"
  (cd "$TMP_YAY/yay" && makepkg -si --noconfirm)
  rm -rf "$TMP_YAY"
fi

if [ -f "$DEMON_DIR/packages/yay.txt" ]; then
  mapfile -t YAY_PKGS < <(grep -vE '^[[:space:]]*(#|$)' "$DEMON_DIR/packages/yay.txt")
  if [ "${#YAY_PKGS[@]}" -gt 0 ]; then
    yay -S --needed --noconfirm "${YAY_PKGS[@]}"
  fi
fi

for repo in "${REPOS[@]}"; do
  name="$(basename "$repo" .git)"
  if [ "$name" != "DemonOS" ]; then
    make -C "$HOME/git/$name"
    sudo make -C "$HOME/git/$name" install
  fi
done

mkdir -p "$HOME/.config"
cp -r "$DEMON_DIR/.config" "$HOME/"
cp -r "$DEMON_DIR/.zshrc" "$HOME/"
cp -r "$DEMON_DIR/.zprofile" "$HOME/"
cp -r "$DEMON_DIR/.xinitrc" "$HOME/"

sudo mkdir -p /etc/chromium/policies/managed
sudo cp "$DEMON_DIR/etc/chromium/policies/managed/demon.json" /etc/chromium/policies/managed/demon.json
sudo chmod 644 /etc/chromium/policies/managed/demon.json

echo "Done"
