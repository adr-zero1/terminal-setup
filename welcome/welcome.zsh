typeset -g _welcome_info="$(fastfetch --logo none --pipe false 2>/dev/null)"
typeset -g _welcome_picture=violet
typeset -g _welcome_tiles=0 _welcome_fresh=1
[[ $WELCOME_TTY == $TTY ]] && _welcome_fresh=0
export WELCOME_TTY=$TTY
typeset -g _welcome_size="" _welcome_live=1 _welcome_tries=0 _welcome_fd=""

if [[ $TERM_PROGRAM == Apple_Terminal && -z $KITTY_WINDOW_ID && -r ~/Library/Fonts/VioletTiles.ttf && -r ~/.config/welcome/violet-tiles/l.txt ]]; then
  _welcome_tiles=1
fi

_welcome_logo() {
  image=0
  if (( _welcome_tiles )); then
    logo=("${(@f)$(<~/.config/welcome/violet-tiles/$1.txt)}")
  elif [[ -n $KITTY_WINDOW_ID && -d ~/.config/welcome/$_welcome_picture ]]; then
    logo=("${(@)${(@f)$(<~/.config/welcome/$_welcome_picture/$1.txt)}/*/${(l:$2:)}}")
    image=1
  else
    logo=("${(@f)$(<~/.config/welcome/$_welcome_picture/$1.txt)}")
  fi
}

_welcome_image() {
  (( image )) || return 0
  local pixels="$(kitten icat --print-window-size 2>/dev/null)" f file
  local -i want=560
  [[ $pixels == <->x<-> ]] && want=$(( $3 * ${pixels#*x} / LINES ))
  for f in ~/.config/welcome/$_welcome_picture/*.png(n); do
    file=$f
    (( ${${f:t}%.png} >= want )) && break
  done
  file="$(print -rn -- $file | base64)"
  print -n "\e[$1A\e[$(( $2 + 1 ))G"
  print -rn -- $'\e_Ga=T,f=100,t=f,C=1,q=2,r='"$3;${file//$'\n'/}"$'\e\\'
  print -n "\e[$1B\r"
}

_welcome_draw() {
  emulate -L zsh -o extended_glob
  local -a info logo sizes
  local line size plain
  local -i image=0 iw=0 lw=0 lh ih free left gap top itop i rows min
  _welcome_size="${COLUMNS}x${LINES}"
  info=("${(@f)_welcome_info}")
  while (( $#info )) && [[ -z ${info[1]//$'\e['[0-9;]#m/} ]]; do shift info; done
  while (( $#info )) && [[ -z ${info[-1]//$'\e['[0-9;]#m/} ]]; do shift -p info; done
  for line in "$info[@]"; do
    plain=${line//$'\e['[0-9;]#m/}
    (( ${(m)#plain} > iw )) && iw=${(m)#plain}
  done
  ih=$#info

  print -n '\e[?7l'
  print
  sizes=(l:34:17:12 m:26:13:9 x:24:12:6 s:18:9:6)
  [[ -z $KITTY_WINDOW_ID ]] && (( ! _welcome_tiles )) && sizes=()
  for size in $sizes; do
    min=${${(s.:.)size}[4]}
    [[ -r ~/.config/welcome/$_welcome_picture/${size%%:*}.txt ]] || continue
    lw=${${(s.:.)size}[2]} lh=${${(s.:.)size}[3]}
    rows=$(( lh > ih ? lh : ih ))
    if (( COLUMNS >= lw + iw + min && LINES >= rows + 4 )); then
      _welcome_logo ${size%%:*} $lw
      free=$(( COLUMNS - lw - iw ))
      left=$(( free / 8 )); (( left < 2 )) && left=2; (( left > 10 )) && left=10
      gap=$(( free / 5 )); (( gap < 4 )) && gap=4; (( gap > 14 )) && gap=14
      top=$(( (rows - lh) / 2 )) itop=$(( (rows - ih) / 2 ))
      for (( i = 1; i <= rows; i++ )); do
        if (( i > top && i <= top + lh )); then
          print -rn -- "${(l:left:)}${logo[i-top]}"
        else
          print -rn -- "${(l:left+lw:)}"
        fi
        if (( i > itop && i <= itop + ih )); then
          print -r -- "${(l:gap:)}${info[i-itop]}"
        else
          print
        fi
      done
      _welcome_image $(( rows - top )) $left $lh
      print -n '\n\e[0m\e[?7h'
      return 0
    fi
  done

  if [[ -n $KITTY_WINDOW_ID || $_welcome_tiles == 1 ]] && (( LINES >= 9 + ih + 6 && COLUMNS >= 24 )); then
    _welcome_logo s 18
    left=$(( (iw - 18) / 2 + 2 )); (( left > COLUMNS - 19 )) && left=$(( COLUMNS - 19 )); (( left < 2 )) && left=2
    for line in "$logo[@]"; do print -r -- "${(l:left:)}$line"; done
    _welcome_image 9 $left 9
    print
  fi
  for line in "$info[@]"; do print -r -- "  $line"; done
  print -n '\n\e[0m\e[?7h'
  return 0
}

_welcome_refresh() {
  (( _welcome_live )) || return 0
  [[ "${COLUMNS}x${LINES}" == "$_welcome_size" ]] && return 0
  if ! zle; then
    (( _welcome_tries++ < 15 )) && _welcome_later
    return 0
  fi
  zle -I
  [[ -n $KITTY_WINDOW_ID ]] && print -rn -- $'\e_Ga=d,q=2\e\\'
  if [[ -n $KITTY_WINDOW_ID ]]; then print -n '\e[H\e[2J'; else print -n '\e[H\e[J'; fi
  (( _welcome_fresh )) && [[ -n $KITTY_WINDOW_ID || $_welcome_tiles == 1 ]] && print -n '\e[3J'
  _welcome_draw
  return 0
}

_welcome_stop() { _welcome_live=0 }

_welcome_later() {
  (( _welcome_live )) || return 0
  [[ -z $_welcome_fd ]] || return 0
  exec {_welcome_fd}< <(sleep 0.12; print)
  zle -F $_welcome_fd _welcome_timer
}

_welcome_timer() {
  local fd=$1
  zle -F $fd
  exec {fd}<&-
  _welcome_fd=""
  _welcome_refresh
}

TRAPWINCH() { _welcome_later; return 0 }

autoload -Uz add-zsh-hook
add-zsh-hook preexec _welcome_stop
_welcome_later

_welcome_draw
