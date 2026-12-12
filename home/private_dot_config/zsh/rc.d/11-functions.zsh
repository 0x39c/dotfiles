#!/usr/bin/env zsh

# Command detection and pipeline helpers

__with_pipe() {
  if [ -t 0 ]; then
    echo "${1:-Error}: must be used with a pipe." >&2
    return 1
  fi
}

has() { command -v "$1" >/dev/null; }

x() {
  __with_pipe "x" || return 1

  case "$1" in
    cd)
      local input_path
      input_path=$(command cat)
      local target_dir=$input_path
      if [ ! -d "$target_dir" ]; then
        target_dir="${target_dir:h}"
        if [ ! -d "$target_dir" ] || [ "." = "$target_dir" ]; then
          echo "Error: 'cd' can't find path \"$input_path\"" >&2
          return 1
        fi
      fi
      cd "$target_dir"
      ;;
    '')
      [[ $ZSH_SUBSHELL -eq 0 ]] || echo "x: must be the last command in a pipeline." >&2

      . <(cat)
      ;;
    *)
      local command_name="$1"
      shift

      local -a args=("$@")
      if [[ "$args" != *"{}"* ]]; then
        args+=("{}")
      fi

      local -a expanded
      local a line
      while read -r line; do
        expanded=()
        for a in "${args[@]}"; do
          expanded+=("${a//\{\}/$line}")
        done
        "$command_name" "${expanded[@]}"
      done
      ;;
  esac
}

s() {
  __with_pipe "s" || return 1
  command cat | tail +$((${1:-1}+1))
}

for i ({1..9}) alias "s$i"="s $i"

n() {
  __with_pipe "n" || return 1
  command cat | awk '{print $'$1'}'
}

for i ({1..9}) alias "n$i"="n $i"

# Project lookup and build wrappers

find_file_up() {
  local root_dir="${CODE_SPACE%/}"
  [[ -n "$root_dir" ]] || root_dir=/
  if [[ "$root_dir" != / && "$PWD" != "$root_dir" && "$PWD" != "$root_dir/"* ]]; then
    echo "find_file_up: outside code directory: $root_dir" >&2
    return 1
  fi

  local filename="$1"
  local current_dir="$PWD"
  while true; do
    if [[ -e "$current_dir/$filename" ]]; then
      echo "$current_dir/$filename"
      return 0
    fi
    [[ "$current_dir" == "$root_dir" || "$current_dir" == / ]] && break
    current_dir="${current_dir:h}"
  done

  return 1
}

gradle() {
  local wrapper_path
  wrapper_path=$(find_file_up gradlew)
  local -a build_command=(command gradle)
  if [ -f "$wrapper_path" ]; then
    build_command=("$wrapper_path")
    echo "Use gradlew" >&2
  fi

  "${build_command[@]}" -Duser.home="$XDG_CACHE_HOME" -I "$GRADLE_USER_HOME/init.gradle" "$@"
}
alias gradlew=gradle

mvn() {
  local wrapper_path
  wrapper_path=$(find_file_up mvnw)
  local -a build_command=(command mvn)
  if [ -f "$wrapper_path" ]; then
    build_command=("$wrapper_path")
    echo "Use mvnw" >&2
  fi

  local -a extra_args=()

  if curl -s --connect-timeout 1 http://127.0.0.1:8081 >/dev/null; then
    echo "Use local nexus" >&2
    extra_args+=("-Pnexus-mine")
  fi

  "${build_command[@]}" \
    -Dmaven.repo.local="$XDG_CACHE_HOME/maven" \
    -s "$MAVEN_USER_HOME/settings.xml" \
    "${extra_args[@]}" \
    "$@"
}
alias mvnw=mvn

# Shell cache cleanup

fixzsh() {
  rm -rf ~/.cache/zsh/*;
}

# File transfer and SSH tunneling

upload() {
  curl -u inx:wudile -T "$1" https://webdav.x
}

rssh() {
  local remote_port=${1:-55555}
  local local_port=${2:-8082}
  local host=${3:-kuailai}

  ssh -o ControlMaster=no \
    -R "0.0.0.0:${remote_port}:127.0.0.1:${local_port}" \
    "$host"
}

# Development containers

de() {
  docker info >/dev/null 2>&1 || colima start || return $?
  docker-compose -f "${XDG_CONFIG_HOME}/compose/develop-compose.yml" "$@"
}

docker-exec() {
  if [[ $# -eq 0 ]]; then
    print -u2 -- 'Usage: docker-exec <container>'
    return 1
  fi
  docker exec -it "$1" /bin/bash
}

# Repository inspection and Homebrew release updates

walk_gits() {
  find . -name .git -type d -execdir sh -c '
    case "$PWD" in
      *nvim*) exit 0 ;;
    esac
    git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
    changes=$(git status --untracked-files=all -s) || exit
    if [ -n "$changes" ]; then
      printf "\033[1;35m%s\033[0m\n" "$PWD"
      printf "%s\n" "$changes"
    fi
  ' \;
}

livecheck() {
  if [[ $# -eq 0 ]]; then
    print -u2 -- 'Usage: livecheck <cask>'
    return 1
  fi

  local output version
  output=$(brew livecheck "$1") || return $?
  local -a versions
  versions=("${(@f)$(printf '%s\n' "$output" | awk '$2 != $4 {print $4}')}")
  for version in "${versions[@]}"; do
    [[ -n "$version" ]] || continue
    brew bump-cask-pr --no-audit --write-only --version="$version" "$1" || return $?
  done
}
