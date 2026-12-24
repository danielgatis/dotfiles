#!/usr/bin/env bash
#
# Usage (on a fresh Mac):
#   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/danielgatis/dotfiles/main/install.sh)"
#
# Do NOT pipe into bash (curl ... | bash): stdin must stay a TTY so the
# Homebrew installer and casks can ask for your sudo password.
#
# Safe to re-run: every step skips what is already installed.

set -eo pipefail

step() { printf "\n\n==> %s\n\n" "$1"; }

cd ~

step "Installing Homebrew"
if [ -x /opt/homebrew/bin/brew ]; then
  BREW=/opt/homebrew/bin/brew
elif [ -x /usr/local/bin/brew ]; then
  BREW=/usr/local/bin/brew
else
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  if [ -x /opt/homebrew/bin/brew ]; then BREW=/opt/homebrew/bin/brew; else BREW=/usr/local/bin/brew; fi
fi
eval "$("$BREW" shellenv)"

step "Installing chezmoi"
brew install chezmoi

step "Applying dotfiles"
if [ -d "$(chezmoi source-path 2>/dev/null)/.git" ]; then
  chezmoi update   # re-run: pull latest and apply
else
  chezmoi init --apply danielgatis
fi

step "Installing Homebrew packages"
if ! brew bundle --global; then
  echo "!! Some packages failed. Fix the error above and run: brew bundle --global"
fi

# Homebrew disabled the alacritty cask (fails Gatekeeper), so install the
# latest release DMG from GitHub instead.
install_alacritty() {
  local api=https://api.github.com/repos/alacritty/alacritty/releases/latest
  local url tmp mnt
  url=$(curl -fsSL "$api" | grep -o '"browser_download_url": *"[^"]*\.dmg"' | head -1 | sed -E 's/.*"(https[^"]+)"$/\1/')
  [ -n "$url" ] || return 1
  tmp=$(mktemp -d)
  curl -fL --progress-bar -o "$tmp/Alacritty.dmg" "$url" || { rm -rf "$tmp"; return 1; }
  mnt=$(hdiutil attach -nobrowse -readonly "$tmp/Alacritty.dmg" | awk -F'\t' '/\/Volumes\//{print $NF}')
  [ -d "$mnt/Alacritty.app" ] && cp -R "$mnt/Alacritty.app" /Applications/
  local ok=$?
  hdiutil detach -quiet "$mnt" || true
  rm -rf "$tmp"
  return $ok
}

step "Installing Alacritty"
if [ -d /Applications/Alacritty.app ]; then
  echo "Alacritty already installed"
elif install_alacritty; then
  echo "If macOS blocks it on first launch: System Settings > Privacy & Security > Open Anyway"
else
  echo "!! Alacritty install failed. Download the DMG from https://github.com/alacritty/alacritty/releases"
fi

step "Installing tmux plugins"
[ -d ~/.tmux/plugins/tpm ] || git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
# Throwaway session so tpm can read the config; only this session is killed,
# so re-running from inside tmux keeps your sessions alive.
tmux has-session -t dotfiles-install 2>/dev/null || tmux new-session -d -s dotfiles-install
~/.tmux/plugins/tpm/bin/install_plugins
tmux kill-session -t dotfiles-install

step "Done"
