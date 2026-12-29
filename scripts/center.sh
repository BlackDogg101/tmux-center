#!/bin/sh
# Usage: center.sh toggle|fit|focus <window_id>
#   toggle  center the only pane of the window, or put it back;
#           with several panes, zoom as usual
#   fit     resize the margins after the window was resized (hook)
#   focus   never leave the cursor in an empty margin (hook)

WIDTH=$(tmux show -gqv @center-width)
WIDTH=${WIDTH:-103}

win=$2

margins() { tmux list-panes -t "$win" -f '#{@margin}' -F '#D'; }
remove()  { for p in $(margins); do tmux kill-pane -t "$p"; done; }

fit() {
    size=$(( ($(tmux display -p -t "$win" '#{window_width}') - WIDTH - 2) / 2 ))
    if [ "$size" -lt 1 ]; then
        remove
    elif [ -n "$(margins)" ]; then
        for p in $(margins); do tmux resize-pane -t "$p" -x "$size"; done
    elif [ "$(tmux display -p -t "$win" '#{window_panes}')" = 1 ]; then
        pane=$(tmux display -p -t "$win" '#D')
        for side in -hdb -hd; do
            m=$(tmux split-window "$side" -l "$size" -t "$pane" -P -F '#D' '')
            tmux set -p -t "$m" @margin 1
        done
    fi
}

case $1 in
toggle)
    if [ -n "$(tmux show -wqv -t "$win" @center)" ]; then
        tmux set-hook -uw -t "$win" window-resized
        tmux set-hook -uw -t "$win" window-pane-changed
        tmux set -uw -t "$win" @center
        remove
    elif [ "$(tmux display -p -t "$win" '#{window_panes}')" = 1 ]; then
        tmux set -w -t "$win" @center 1
        fit
        tmux set-hook -w -t "$win" window-resized "run-shell '$0 fit $win'"
        tmux set-hook -w -t "$win" window-pane-changed "run-shell '$0 focus $win'"
    else
        tmux resize-pane -Z -t "$win"
    fi ;;
fit) fit ;;
focus)
    [ -n "$(tmux display -p -t "$win" '#{@margin}')" ] || exit 0
    pane=$(tmux list-panes -t "$win" -f '#{?@margin,0,1}' -F '#D' | head -1)
    # The program has exited and only margins are left: close the window.
    if [ -n "$pane" ]; then tmux select-pane -t "$pane"; else tmux kill-window -t "$win"; fi ;;
esac
exit 0
