#!/usr/bin/env zsh

# Isolated shell environment

zshEnv() {
  local temp_dir
  temp_dir=$(mktemp -d) || return $?
  (
    cd "$temp_dir" || exit $?
    local -a terminal_env
    terminal_env=("HOME=$PWD" "TERM=$TERM")
    [[ -n "$TERMINFO" ]] && terminal_env+=("TERMINFO=$TERMINFO")
    env -i "${terminal_env[@]}" zsh -d
  )
  local shell_result=$?
  cd "$HOME" || return $?
  rm -rf -- "$temp_dir" || return $?
  return "$shell_result"
}

# Remove chezmoi-managed files and state

chezmoi_clean() {
  local managed_output managed
  managed_output=$(chezmoi managed --path-style absolute --nul-path-separator) || return $?
  local -a managed_paths
  managed_paths=("${(@0)managed_output}")
  for managed in "${managed_paths[@]}"; do
    if [[ -f "$managed" ]]; then
      rm -v -- "$managed" || return $?
    fi
  done

  chezmoi purge
}

# Terminal keyboard reference

function sheet_shortcuts {
  echo '
    shortcuts for xterm:
      ctrl+A          ctrl+E    ─┐
      ┌─────────┬──────────┐     │
      │  alt+B  │ alt+F    │     ├─► Moving
      │  ┌──────┼────┐     │     │
      ▼  ▼      │    ▼     ▼    ─┘
    $ cp assets-|files dist/
         ◄────── ────►          ─┐
          ctrl+W alt+D           │
                                 ├─► Erasing
      ◄───────── ──────────►     │
        ctrl+U     ctrl+K       ─┘
        ctrl+/ ──► Undo
  '
}

# Remove macOS metadata and trash

clearDSAndTrash() {
  fd --hidden --no-ignore --glob '.DS_Store' "$HOME" \
    | xargs -r -I {} rm -rv "{}"

  fd --hidden --no-ignore --glob '.Trash' "$HOME" \
    | sed 's:/$::' \
    | grep -Fvx "$HOME/Library/Mobile Documents/.Trash" \
    | xargs -r -I {} sudo rm -rv "{}"
}

# Homebrew and plugin updates

u() {
  (( $+commands[brew] )) && brew update
  (( $+functions[zinit] )) && zinit update -p
}
