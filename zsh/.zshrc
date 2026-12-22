if [[ -o interactive && -t 1 && $SHLVL -eq 1 ]] && command -v fastfetch >/dev/null; then
  source ~/.config/welcome/welcome.zsh
fi

if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="powerlevel10k/powerlevel10k"

plugins=(
  git
  macos
  colored-man-pages
)

if [[ -f "$ZSH/oh-my-zsh.sh" ]]; then
  source "$ZSH/oh-my-zsh.sh"
fi

export PATH="$HOME/.antigravity/antigravity/bin:$PATH"
export PATH="$PATH:$HOME/.spicetify"
export PATH="$HOME/.local/bin:$PATH"

alias '..'='cd ..'
alias '...'='cd ../..'
alias '....'='cd ../../..'

alias c='clear'
alias cl='clear'

if command -v eza >/dev/null 2>&1; then
  export EZA_CONFIG_DIR="$HOME/.config/eza"
  export LS_COLORS="di=1;34:ln=36:so=90:pi=90:ex=1;32:bd=31:cd=31:su=35:sg=35:tw=1;34:ow=1;34"
  alias ls='eza --icons=auto --color=auto --group-directories-first'
  alias la='ls -a'
  alias l='ls -lh --no-user --no-permissions --time-style=relative --git'
  alias ll='ls -lah --no-user --time-style=relative --git'
  alias lsa='ll'
  alias lsize='ll --total-size --sort=size --reverse'
  alias lt='ls --tree --level=2 --ignore-glob=".git|node_modules"'
  alias ltree='ls --tree --ignore-glob=".git|node_modules"'
else
  alias ll='ls -lah'
  alias la='ls -A'
fi

alias zshrc='nano ~/.zshrc'
alias reload='source ~/.zshrc'

alias gs='git status'
alias gl='git log --oneline --graph --decorate -15'
alias gp='git pull'
alias gb='git branch'

alias ds='ollama run deepseek-r1'

alias ports='lsof -nP -iTCP -sTCP:LISTEN'
alias myip='curl -s https://api.ipify.org; echo'

alias shut='sudo shutdown'

if command -v fzf >/dev/null 2>&1; then
  export FZF_DEFAULT_OPTS="--height=60% --layout=reverse --border=rounded --walker-skip=.git,node_modules,Library --color=bg+:#313244,spinner:#f5e0dc,hl:#f38ba8,fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc,marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8,border:#6c7086"
  export FZF_CTRL_T_OPTS="--preview 'if [ -d {} ]; then eza --tree --level=2 --icons=always --color=always {}; else bat --style=numbers --color=always --line-range=:200 {}; fi'"
  source <(fzf --zsh)
fi

alias lg='lazygit'
alias netinfo='fastfetch -c ~/.config/fastfetch/netinfo.jsonc'

function y() {
  local tmp cwd
  tmp="$(mktemp -t yazi-cwd)"
  yazi "$@" --cwd-file="$tmp"
  cwd="$(<"$tmp")"
  rm -f -- "$tmp"
  [[ -n "$cwd" && "$cwd" != "$PWD" ]] && builtin cd -- "$cwd"
  return 0
}

if [[ -f /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
  source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
elif [[ -f /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.plugin.zsh ]]; then
  source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.plugin.zsh
fi

if [[ -f /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
  source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
fi

[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init zsh)"
fi
