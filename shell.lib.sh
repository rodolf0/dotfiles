# attach to existing tmux session or create a new one
tux() {
  local __tmuxsesid="${USER}_$(hostname -s)"
  tmux -2 -u new-session -AD -s "$__tmuxsesid"
}

tcopy() {
    # Ensure raw binary data is processed cleanly without line-breaks
    local b64=$(printf "%s" "$*" | base64 | tr -d '\n\r')
    if [ -n "$TMUX" ]; then
        # Tmux handles transmission natively via -w flag
        printf "%s" "$*" | tmux load-buffer -w - 2>/dev/null
    elif [ -n "$SSH_TTY" ]; then
        # Over SSH direct: Explicit target path required for network boundaries
        printf "\033]52;c;%s\007" "$b64" > "$SSH_TTY"
    else
        # Local Native Terminal (WezTerm/Alacritty/Kitty): 
        # Emitting to standard output allows the emulator to intercept directly
        printf "\033]52;c;%s\007" "$b64"
    fi
}

# output tmux highlight to stdout
tb() {
  tmux save-buffer -;
}

# highlight regex matches in stdout
hl() {
  [ $# -eq 0 ] && { cat; return; }
  local sede=()
  local i=1
  while [ $# -gt 0 ]; do
    sede+=(-e "s!\\($1\\)!"$'\e'"[$((30 + i % 8))m\\1"$'\e'"[0m!g")
    shift
    ((i++))
  done
  sed "${sede[@]}"
}

# add splits every 3 digits
thousands() {
  sed ':a;s!\B[0-9]\{3\}\>!,&!; ta'
}

# get frequency of input
freq() {
  sort | uniq -c | sort -nr
}

# get some stats of input
stats() {
  sort -n |
    awk 'BEGIN{ i=0; t=0; }
    NR == 1 {min=$1; max=$1}
    NR > 1 && $1 < min { min = $1 }
    NR > 1 && $1 > max { max = $1 }
    { t+=$1; s[i]=$1; i++; }
    END {
      print NR, t/NR, min,
      s[int(NR*0.01-0.5)],
      s[int(NR*0.02-0.5)],
      s[int(NR*0.05-0.5)],
      s[int(NR*0.25-0.5)],
      s[int(NR*0.50-0.5)],
      s[int(NR*0.90-0.5)],
      s[int(NR*0.95-0.5)],
      s[int(NR*0.99-0.5)],
      max
    }' 2>/dev/null |
    if [ "$1" = -h ]; then
      { echo "count avg min p1 p2 p5 p25 p50 p90 p95 p99 max"; cat -; } |
      column -t
    else
      cat -
    fi
}

g() {
  if ! [ -f "$HOME/.dirtree_cache" ]; then
    echo "Missing ~/.dirtree_cache" >&2
    echo "Add crontab:
46 */2 * * * /bin/find <paths> -type d \
-a \( -path '*/.*' -prune -o -print \) \
2>/dev/null > ~/.dirtree_cache.tmp && \
/bin/mv ~/.dirtree_cache.tmp ~/.dirtree_cache"
    return 1
  fi
  local dest_path
  if [ $# -gt 0 ]; then
    dest_path=$(fzf +m -f "$*" < "$HOME/.dirtree_cache" | head -1)
  else
    dest_path=$(fzf +m --height 15 -q "$*" < "$HOME/.dirtree_cache")
  fi
  [ -z "$dest_path" ] && return 0
  [ -d "$dest_path" ] && cd "$dest_path" || cd "$(dirname "$dest_path")"
}

gd() {
  if ! [ -f "$HOME/.dirhist" ]; then
    echo "Missing ~/.dirhist" >&2
    return 1
  fi
  local dest_path
  dest_path=$(sed "s,${HOME},~," < "$HOME/.dirhist" | hl / | fzf --ansi --exact +m --height 15 -q "$*")
  [ -z "$dest_path" ] && return 0
  dest_path="${dest_path/#\~/$HOME}"
  echo "$dest_path"
  [ -d "$dest_path" ] && cd "$dest_path" || cd "$(dirname "$dest_path")"
}

pf() {
  ps -eo pid,user,start,state,wchan,rss,vsz,%mem,%cpu,nlwp,args |
    fzf --header-lines=1
}

vimf() {
  local files=()
  mapfile -t files < <(sed 's,:.*$,,' | sort -u)
  [ ${#files[@]} -eq 0 ] && return 0
  "${EDITOR:-nvim}" -O "${files[@]}" </dev/tty
}

# resume an agy conversation via fzf
agyc() {
  local selection conv_id
  selection=$(
    agy conversations list --sort age --limit 0 |
      {
        IFS= read -r _
        IFS= read -r _
        IFS= read -r header
        printf '%s\n' "$header"
        grep -v '(untitled)$' | tac
      } |
      fzf --header-lines=1 --reverse
  )
  [[ -z "$selection" ]] && return 0
  conv_id=$(awk '{print $1}' <<< "$selection")
  agy --dangerously-skip-permissions --conversation="$conv_id"
}
