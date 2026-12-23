# Terminal setup

My macOS terminal: kitty and Apple's Terminal with the Catppuccin Mocha colors, a Powerlevel10k prompt, modern command-line tools and a welcome screen with Violet Evergarden next to my network and system info. It also has my top bar, made with SketchyBar.

![Preview](docs/preview.png)

## What's inside

| Folder | What it is | Goes to |
|---|---|---|
| `zsh/` | Shell settings and the Powerlevel10k prompt | `~/.zshrc`, `~/.p10k.zsh` |
| `welcome/` | Welcome screen shown in each new window | `~/.config/welcome` |
| `fonts/` | `VioletTiles.ttf`, the picture cut into font tiles for Apple's Terminal | `~/Library/Fonts` |
| `kitty/` | kitty settings and colors | `~/.config/kitty` |
| `terminal/` | Apple's Terminal profile | imported into Terminal |
| `fastfetch/` | The info panel and `netinfo` | `~/.config/fastfetch` |
| `bat/`, `btop/`, `eza/`, `yazi/`, `lazygit/` | Colors and settings for each tool | `~/.config/...` |
| `nvim/` | Catppuccin theme for LazyVim | `~/.config/nvim/lua/plugins` |
| `sketchybar/` | The top bar, its panels and icons | `~/.config/sketchybar` |
| `tools/` | Script to change the picture | stays here |
| `Brewfile` | Every tool to install | used by Homebrew |

## Install

1. Install [Homebrew](https://brew.sh) and log in to GitHub with `gh auth login`.
2. Run:

```sh
gh repo clone terminal-setup ~/terminal-setup
cd ~/terminal-setup
./install.sh
```

3. Open a new window.

The script installs the tools, Oh My Zsh and Powerlevel10k, copies every setting into place, sets up git with delta and makes Catppuccin Mocha the default profile in Apple's Terminal. It also installs SketchyBar (it builds it from source if Homebrew can't), builds the bar's panels, hides the Mac menu bar and starts the bar now and at every login. If a file already exists and is different, it is kept next to the new one as `name.backup-DATE`. Running it again changes nothing that is already up to date.

In VS Code, the script installs the Catppuccin extension. Pick it with `Cmd+K` then `Cmd+T` and choose **Catppuccin Mocha**.

## The welcome screen

- In **kitty** the picture is a real image. In **Apple's Terminal** it is printed with the `VioletTiles` font, so it behaves like text.
- She sits next to the info like a distro logo and scrolls up with the text.
- Before the first command, the layout follows the window size: side by side, stacked, or text only in very small windows.
- In kitty, switch to the Apple logo by changing `_welcome_picture=violet` to `_welcome_picture=apple` in `~/.config/welcome/welcome.zsh`.
- To turn the welcome screen off, delete its first three lines in `~/.zshrc`.

## The bar

A solid dark bar in the Tokyo Night colors that takes the place of the Mac menu bar.

![The bar with the menu and the Control panel open](docs/bar.jpg)

| Part | Shows | Click |
|---|---|---|
| Logo | | Menu: About This Mac, System Settings, App Store, Activity Monitor, iTerm2, log out, lock, sleep, restart, shut down |
| `1` to `6` | Desktops, the current one is lit | |
| App icons | Open apps, the one in front is lit | Brings the app to the front |
| App name | The app in front | |
| Music | The song playing in Spotify | Opens Spotify |
| Clock | Day, date and time | |
| Timer | The study timer, only while it runs | Opens the Study panel · right click pauses or resumes |
| Network | Download speed | Opens the Security panel |
| CPU · RAM | How much is used | CPU opens Activity Monitor |
| Brightness · Volume | Levels | Scroll to change · click opens the Control panel |
| Battery | Charge | Opens battery settings |
| Wallpaper | Only with my animated wallpaper, which is not in this repo | Pauses or plays it · right click shows or hides its info |
| Sliders | | Opens the Control panel |
| Small icons | Background apps while they run: Ollama, Amethyst, a VPN, desktop pets | Opens the app |

The panels close with `Esc` or a click outside.

- **Control**: Wi-Fi, Bluetooth, dark mode, Awake (keeps the Mac awake), volume and brightness (tap the speaker to mute), a Spotify player, CPU, RAM and battery, and shortcuts to Sound, Displays, Network and System Settings.
- **Security**: firewall, VPN, disk encryption, system protection, the local IP (click to copy it) and the apps listening on ports, with the ones your network can reach shown first.
- **Study**: a 25/5 or 50/10 timer with a sound and a notice at the end of each part, the sessions finished today, and your UTM and Parallels virtual machines, which you can start from there.

Good to know:

- To show the song, the bar needs to control Spotify. Click **Allow** when macOS asks, or turn it on later in System Settings > Privacy & Security > Automation.
- The virtual machines are found during the install, in your home folder, Downloads, Documents, Desktop and Parallels. After adding one, run `~/.config/sketchybar/plugins/machines.sh`.
- To change the small icons, edit the `TRAY` list in `~/.config/sketchybar/sketchybarrc` and the list in `plugins/tray.sh`. Each icon is `icons/name.png`.
- After editing anything, run `sketchybar --reload`.
- With Amethyst, run `defaults write com.amethyst.Amethyst screen-padding-top -int 28` and restart it, so windows stay below the bar.
- If the bar crashes, it starts again by itself.

## Tools

| Tool | What it does | How to use it |
|---|---|---|
| **eza** | `ls` with icons and colors | `ls` · `la` hidden files · `l` details · `ll` details + hidden · `lsize` by size · `lt` tree, 2 levels · `ltree` full tree |
| **bat** | `cat` with colors and line numbers | `bat file` · `bat -p file` plain |
| **fzf** | Fuzzy search | `Ctrl+R` past commands · `Ctrl+T` files with preview · `Esc` then `c` jump into a folder · `**` then `Tab` completes a path |
| **zoxide** | `cd` that remembers folders | `z name` · `zi` pick from a list |
| **yazi** | File manager | `y` |
| **lazygit** | Visual git | `lg` |
| **delta** | Nicer git diffs | automatic in `git diff`, `git show`, `git log -p` |
| **btop** | CPU, memory, disk, network, processes | `btop` |
| **dust** | What takes disk space | `dust` · `dust -d 1 ~` |
| **fastfetch** | The info panel | `fastfetch` · `netinfo` adds the public IP |

## Shortcuts

| Type | Does |
|---|---|
| `..` · `...` · `....` | Go up 1, 2 or 3 folders |
| `c` · `cl` | Clear the screen |
| `gs` · `gl` · `gp` · `gb` | git status · history graph · pull · branches |
| `ports` | Apps listening on network ports |
| `myip` | Public IP |
| `zshrc` · `reload` | Edit the shell settings · apply them |
| `ds` | DeepSeek R1 in Ollama |
| `shut` | Shut down |

## Keys

| App | Keys |
|---|---|
| **yazi** | arrows or `h j k l` move · `Enter` open · `Space` select · `y` copy · `x` cut · `p` paste · `d` trash · `r` rename · `a` new file (end with `/` for a folder) · `/` search · `q` quit · `Q` quit without changing folder |
| **lazygit** | `Space` stage · `a` stage all · `c` commit · `P` push · `p` pull · `Tab` next panel · `/` filter · `?` all keys · `q` quit |
| **btop** | arrows select · `f` filter · `k` stop a process · `Esc` menu · `q` quit |

| Action | kitty | Apple's Terminal |
|---|---|---|
| New window | `Cmd+N` | `Cmd+N` |
| New tab | `Cmd+T` | `Cmd+T` |
| Close tab | `Cmd+W` | `Cmd+W` |
| Next or previous tab | `Cmd+Shift+]` · `Cmd+Shift+[` | `Cmd+Shift+]` · `Cmd+Shift+[` |
| Split the window | `Cmd+Enter` | |
| Text size | `Cmd +` · `Cmd -` · `Cmd+0` | `Cmd +` · `Cmd -` · `Cmd+0` |
| Clear with scrollback | `Cmd+Option+K` | `Cmd+K` |
| Search the screen | `Cmd+F` | `Cmd+F` |

## Search and history

| Want | Use |
|---|---|
| An old command | `Ctrl+R` and type part of it · or type the start and press `↑` |
| The whole history | `history` · `history -20` last 20 · `history -i` with dates · `history \| grep ssh` |
| Run again | `!!` last command · `sudo !!` · `!42` number 42 · `!git` last git command, shown first, `Enter` runs it |
| Keep a command out of history | start it with a space |
| A file by name | `Ctrl+T` · `find ~/Documents -iname "*name*"` · `mdfind -name name` |
| Text inside files | `grep -rni "word" .` · `mdfind "word"` |
| A command you don't know | `man -k word` · `man ls` · `ls --help` · `type ll` · `alias \| grep git` |

## Change the picture

Use a PNG with a transparent background, in portrait, about 4 by 5.

```sh
python3 -m pip install fonttools pillow numpy
python3 tools/make-picture.py my-picture.png
./install.sh
```

This rebuilds the font tiles for Apple's Terminal and the kitty pictures. Open a new window to see it. If Terminal still shows the old picture, quit it and open it again.

## Undo

- Every file the script replaced is next to the new one as `name.backup-DATE`. Delete the new one and remove `.backup-DATE` from the old name.
- Remove the picture font with `rm ~/Library/Fonts/VioletTiles.ttf`.
- In Apple's Terminal, pick another profile in Settings > Profiles and click **Default**.
- Remove the bar and bring back the Mac menu bar:

```sh
launchctl bootout gui/$(id -u)/local.sketchybar
rm ~/Library/LaunchAgents/local.sketchybar.plist
osascript -e 'tell application "System Events" to tell dock preferences to set autohide menu bar to false'
```
