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

sketchybar_version=2.24.1
sketchybar_sum=802c689799ecec741f5bff1926c37f247fd6ad23524edfbccc9a0f817fd7238a

build_sketchybar() {
  local tmp=$(mktemp -d)
  local src=$tmp/SketchyBar-$sketchybar_version
  curl -fsSL "https://github.com/FelixKratz/SketchyBar/archive/refs/tags/v$sketchybar_version.tar.gz" -o $tmp/sketchybar.tar.gz || return 1
  if ! print "$sketchybar_sum  $tmp/sketchybar.tar.gz" | shasum -a 256 -c --status; then
    print "  The download is not the expected file."
    return 1
  fi
  tar -xzf $tmp/sketchybar.tar.gz -C $tmp || return 1
  if ! env -u CFLAGS -u LDFLAGS make -C $src &>$tmp/build.log; then
    print "  The build failed, see $tmp/build.log"
    return 1
  fi
  codesign --force -s - $src/bin/sketchybar &>/dev/null || return 1
  mkdir -p ~/.local/bin
  cp $src/bin/sketchybar ~/.local/bin/sketchybar || return 1
  rm -rf $tmp
}

setup_bar() {
  local bar=$HOME/.config/sketchybar agent=$HOME/Library/LaunchAgents/local.sketchybar.plist
  local domain=gui/$(id -u) sb new n=0
  sb=$(whence -p sketchybar) || sb=
  [[ -z $sb && -x ~/.local/bin/sketchybar ]] && sb=~/.local/bin/sketchybar
  if [[ -z $sb ]]; then
    print "  Installing SketchyBar"
    if brew install FelixKratz/formulae/sketchybar; then
      sb=$(brew --prefix)/bin/sketchybar
    else
      print "  Homebrew could not install it, building it from source"
      build_sketchybar || return 1
      sb=~/.local/bin/sketchybar
    fi
  fi

  mkdir -p $bar/bin $bar/state
  if [[ ! -x $bar/bin/panel || $bar/src/panel.swift -nt $bar/bin/panel ]]; then
    print "  Building the panels"
    swiftc -O $bar/src/panel.swift -o $bar/bin/panel || return 1
  fi
  if [[ ! -x $bar/bin/brightness || $bar/src/brightness.c -nt $bar/bin/brightness ]]; then
    clang -O2 $bar/src/brightness.c -o $bar/bin/brightness -framework CoreGraphics -F /System/Library/PrivateFrameworks -framework DisplayServices || return 1
  fi
  $bar/plugins/machines.sh >/dev/null

  new=$(mktemp)
  cat >$new <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>local.sketchybar</string>
  <key>ProgramArguments</key><array><string>$sb</string></array>
  <key>EnvironmentVariables</key>
  <dict>
    <key>PATH</key><string>$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
    <key>LANG</key><string>en_US.UTF-8</string>
  </dict>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
  <key>ThrottleInterval</key><integer>5</integer>
  <key>ProcessType</key><string>Interactive</string>
  <key>LimitLoadToSessionType</key><string>Aqua</string>
</dict>
</plist>
EOF
  mkdir -p ${agent:h}
  if ! cmp -s $new $agent; then
    mv $new $agent
    chmod 644 $agent
  fi
  rm -f $new

  if launchctl print $domain/homebrew.mxcl.sketchybar &>/dev/null; then
    brew services stop sketchybar &>/dev/null
  fi
  launchctl enable $domain/local.sketchybar
  launchctl bootout $domain/local.sketchybar &>/dev/null
  while launchctl print $domain/local.sketchybar &>/dev/null && (( n++ < 25 )); do sleep 0.2; done
  launchctl bootstrap $domain $agent || return 1

  if ! osascript -e 'tell application "System Events" to tell dock preferences to set autohide menu bar to true' &>/dev/null; then
    print "  To hide the Mac menu bar, open System Settings, search for menu bar and set it to hide automatically."
  fi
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
put sketchybar/sketchybarrc ~/.config/sketchybar/sketchybarrc
put sketchybar/colors.sh ~/.config/sketchybar/colors.sh
put sketchybar/plugins ~/.config/sketchybar/plugins
put sketchybar/icons ~/.config/sketchybar/icons
put sketchybar/src ~/.config/sketchybar/src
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

print "Setting up the bar"
setup_bar || print "  The bar is not running. Fix the problem above and run ./install.sh again."

if command -v code &>/dev/null; then
  code --install-extension catppuccin.catppuccin-vsc &>/dev/null || true
fi

print "Done. Open a new terminal window."
