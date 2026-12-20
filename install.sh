#!/usr/bin/env bash
#
# Usage (on a fresh Mac):
#   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/danielgatis/dotfiles/main/install.sh)"
#
# Do NOT pipe into bash (curl ... | bash): stdin must stay a TTY so the
# Homebrew installer and casks can ask for your sudo password.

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
chezmoi init --apply danielgatis

step "Installing Homebrew packages"
if ! brew bundle --global; then
  echo "!! Some packages failed. Fix the error above and run: brew bundle --global"
fi

step "Installing tmux plugins"
[ -d ~/.tmux/plugins/tpm ] || git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
tmux start-server
tmux new-session -d -s dotfiles-install
~/.tmux/plugins/tpm/bin/install_plugins
tmux kill-server

step "Done"
cat <<'EOF'
Manual steps left:
  - Install Xcode from the App Store, then: sudo xcodebuild -license accept
  - Open Android Studio once to download the Android SDK
  - Create ~/.gitconfig.local (work-specific git settings)
  - Copy SSH keys to ~/.ssh (id_ed25519, id_ed25519_bwz)
  - Import ~/RectangleConfig.json in Rectangle
  - Open a new terminal
EOF
