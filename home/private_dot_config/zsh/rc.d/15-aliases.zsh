#!/usr/bin/env zsh

# Output redirection

alias -g NO="1>/dev/null"
alias -g NE="2>/dev/null"
alias -g NA=">/dev/null 2>&1"

# Alias helpers and directory navigation

+ᴀʟᴀɪꜱ_array() for i ("$@[2,-1]") alias $i=$1
+ᴀʟᴀɪꜱ_cd_dots() alias "${(l:$1::.:)}"="cd ${(l:3*$1-4::/..:)}"

alias h="cd $HOME"
alias "/"="cd /"
for i ({2..5}) +ᴀʟᴀɪꜱ_cd_dots $i

# Python, editor and file listing

+ᴀʟᴀɪꜱ_array python3 py python
+ᴀʟᴀɪꜱ_array nvim v vi vim

if has eza; then
  alias ls='eza --icons --git --group-directories-first --sort=type'
  alias ll='ls --all --long --group --time-style=iso'
  +ᴀʟᴀɪꜱ_array ll l la
fi

# Package management and common commands

alias b="brew"
alias c="chezmoi"
alias grep='grep --color=auto'

# Network and process inspection

alias get-my-ip='curl -s cip.cc'
alias ps-grep="ps aux | grep -v grep | grep -i -e VSZ -e"
alias p=ps-grep
alias get-open-ports='lsof -i -n -P | grep TCP'

# Container, repository and file utilities

alias fd="fd --hidden --no-ignore"
alias mvfilter='rsync -a --remove-source-files --exclude="opencollection.yml" --exclude="environments"'
