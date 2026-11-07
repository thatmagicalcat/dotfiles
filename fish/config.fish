# Hide welcome message
set fish_greeting
set VIRTUAL_ENV_DISABLE_PROMPT 1

# Set settings for https://github.com/franciscolourenco/done
set -U __done_min_cmd_duration 5000
set -U __done_notification_urgency_level low

# apply .profile: use this to put fish compatible .profile stuff in
if test -f ~/.fish_profile
    source ~/.fish_profile
end

# Add ~/.local/bin to PATH
if test -d ~/.local/bin
    if not contains -- ~/.local/bin $PATH
        set -p PATH ~/.local/bin
    end
end

if status --is-interactive
    source ("/run/current-system/sw/bin/starship" init fish --print-full-init | psub)
end

# if status --is-interactive
#     and type -q tmux
#     and test -z "$TMUX"
#     and not string match -qr '^screen|^tmux' "$TERM"
#
#     if tmux has-session -t main 2>/dev/null
#         exec tmux -u attach -t main
#     else
#         exec tmux -u new -s main
#     end
# end

## Functions
# Functions needed for !! and !$ https://github.com/oh-my-fish/plugin-bang-bang
function __history_previous_command
    switch (commandline -t)
        case "!"
            commandline -t $history[1]
            commandline -f repaint
        case "*"
            commandline -i !
    end
end

function short_pwd
    pwd | sed -e "s|$HOME|~|"
end

function fish_right_prompt
    echo -n "[ $(short_pwd) ] $(date "+%H:%M:%S") "
end

function silent
    eval "$argv > /dev/null 2> /dev/null"
end

function __history_previous_command_arguments
    switch (commandline -t)
        case "!"
            commandline -t ""
            commandline -f history-token-search-backward
        case "*"
            commandline -i '$'
    end
end

if [ "$fish_key_bindings" = fish_vi_key_bindings ]
    bind -Minsert ! __history_previous_command
    bind -Minsert '$' __history_previous_command_arguments
else
    bind ! __history_previous_command
    bind '$' __history_previous_command_arguments
end

# Fish command history
function history
    builtin history --show-time='%F %T '
end

function backup --argument filename
    cp $filename $filename.bak
end

function copy
    set count (count $argv | tr -d \n)
    if test "$count" = 2; and test -d "$argv[1]"
        set from (echo $argv[1] | trim-right /)
        set to (echo $argv[2])
        command cp -r $from $to
    else
        command cp $argv
    end
end

if status --is-interactive && type -q tinyfetch
    echo
    tinyfetch
    greeter
end

function mirror
    adb -s HGAMKE18 reverse tcp:5900 tcp:5900 && wayvnc --output=HDMI-A-1 0.0.0.0 5900 --render-cursor -g -f 60; adb kill-server
end

set -x MANPAGER bat

set -q GHCUP_INSTALL_BASE_PREFIX[1]; or set GHCUP_INSTALL_BASE_PREFIX $HOME
set -gx PATH $HOME/.cabal/bin $PATH /home/thatmagicalcat/.ghcup/bin # ghcup-env

zoxide init fish | source

set --export BUN_INSTALL "$HOME/.bun"
set --export PATH $BUN_INSTALL/bin $PATH

set -gx PNPM_HOME "/home/thatmagicalcat/.local/share/pnpm"
if not string match -q -- $PNPM_HOME $PATH
  set -gx PATH "$PNPM_HOME" $PATH
end

source $HOME/.config/fish/alias.fish
source $HOME/.config/fish/env.fish
source $HOME/.config/fish/completions/*.fish

# # terminal-wakatime setup
# set -gx PATH "$HOME/.wakatime" $PATH
# terminal-wakatime init fish | source

direnv hook fish | source

# opencode
fish_add_path /home/thatmagicalcat/.opencode/bin
