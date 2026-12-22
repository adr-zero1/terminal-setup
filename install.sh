#!/bin/zsh
set -e
cd "${0:A:h}"
stamp=$(date +%Y-%m-%d-%H%M%S)

put() {
  local src=$1 dst=$2
  mkdir -p "${dst:h}"
  if [[ -e $dst || -L $dst ]]; then
    diff -rq "$src" "$dst" &>/dev/null && return 0
    mv "$dst" "$dst.backup-$stamp"
    print "  old ${dst/#$HOME/~} kept as ${dst:t}.backup-$stamp"
  fi
  cp -R "$src" "$dst"
}

if ! command -v brew &>/dev/null; then
  print "Homebrew is missing. Install it from https://brew.sh and run ./install.sh again."
  exit 1
fi

print "Installing the tools"
brew bundle --file Brewfile

if [[ ! -d ~/.oh-my-zsh ]]; then
  print "Installing Oh My Zsh"
  RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi
if [[ ! -d ~/.oh-my-zsh/custom/themes/powerlevel10k ]]; then
  print "Installing Powerlevel10k"
  git clone --depth=1 https://github.com/romkatv/powerlevel10k.git ~/.oh-my-zsh/custom/themes/powerlevel10k
fi

print "Copying the settings"
put zsh/.zshrc ~/.zshrc
put zsh/.p10k.zsh ~/.p10k.zsh
put welcome ~/.config/welcome
put kitty ~/.config/kitty
put fastfetch ~/.config/fastfetch
put bat ~/.config/bat
put btop ~/.config/btop
put eza ~/.config/eza
put yazi ~/.config/yazi
put lazygit/config.yml ~/Library/Application\ Support/lazygit/config.yml
put fonts/VioletTiles.ttf ~/Library/Fonts/VioletTiles.ttf
if [[ -d ~/.config/nvim/lua/plugins ]]; then
  put nvim/theme.lua ~/.config/nvim/lua/plugins/theme.lua
fi

print "Setting up git with delta"
git config --global core.pager delta
git config --global interactive.diffFilter "delta --color-only"
git config --global delta.navigate true
git config --global delta.line-numbers true
git config --global delta.syntax-theme "Catppuccin Mocha"

print "Setting up Apple's Terminal"
if ! defaults read com.apple.Terminal "Window Settings" 2>/dev/null | grep -q '"Catppuccin Mocha"'; then
  open "terminal/Catppuccin Mocha.terminal"
  sleep 2
fi
if ! osascript -e 'tell application "Terminal"' -e 'set default settings to settings set "Catppuccin Mocha"' -e 'set startup settings to settings set "Catppuccin Mocha"' -e 'end tell' &>/dev/null; then
  print "  In Terminal, open Settings > Profiles, pick Catppuccin Mocha and click Default."
fi

if command -v code &>/dev/null; then
  code --install-extension catppuccin.catppuccin-vsc &>/dev/null || true
fi

print "Done. Open a new terminal window."
