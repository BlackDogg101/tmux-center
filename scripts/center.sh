#!/bin/sh
# Usage: center.sh toggle|fit|focus <window_id>
#   toggle  center the active pane of the window, or put it back
#   fit     adjust the sizes after the window was resized (hook)
#   focus   keep the cursor in the centered pane (hook)
#
# The centered pane is lifted out of the layout and floated on top of an empty
# floating pane, which covers the whole window and hides everything else.

# Anything run-shell prints ends up on top of the user's screen.
exec >/dev/null 2>&1

win=$2
WIDTH=$(tmux show -gqv @center-width)
WIDTH=${WIDTH:-103}

get()   { tmux show -wqv -t "$win" "$1"; }
ask()   { tmux display -p -t "$win" "$1"; }
panes() { tmux list-panes -t "$win" -F '#D' | sort | tr '\n' ' '; }

# Pane ids only grow: an id above the background's was made while centered.
is_new() { [ "${1#%}" -gt "${bg#%}" ]; }

# W, H: window size; w: pane width; x: position of its left border.
# The pane is two lines taller than the window and starts at -1, so only the
# side borders show. In a narrow window they are pushed off screen as well.
geometry() {
    W=$(ask '#{window_width}')
    H=$(ask '#{window_height}')
    if [ "$W" -ge $((WIDTH + 2)) ]; then
        w=$WIDTH x=$(((W - WIDTH - 2) / 2))
    else
        w=$W x=-1
    fi
}

unzoom() {
    [ "$(ask '#{window_zoomed_flag}')" = 1 ] && tmux resize-pane -Z -t "$win"
}

on() {
    unzoom
    pane=$(ask '#D')
    layout=$(ask '#{window_layout}')
    before=$(panes)
    geometry
    # An empty command makes a pane with no process in it.
    bg=$(tmux new-pane -d -t "$win" -B none -x 100% -y 100% -X 0 -Y 0 -P -F '#D' '') || return
    if ! tmux break-pane -W -s "$pane" -x $((w + 2)) -y $((H + 2)) -X $x -Y -1; then
        tmux kill-pane -t "$bg"
        return
    fi
    tmux set -w -t "$win" @center_bg "$bg"
    tmux set -w -t "$win" @center_layout "$layout"
    tmux set -w -t "$win" @center_panes "$before"
    tmux set -w -t "$win" @center "$pane"
    tmux set-hook -w -t "$win" window-resized "run-shell \"'$0' fit $win\""
    tmux set-hook -w -t "$win" window-pane-changed "run-shell \"'$0' focus $win\""
}

off() {
    tmux set-hook -uw -t "$win" window-resized
    tmux set-hook -uw -t "$win" window-pane-changed
    unzoom
    layout=$(get @center_layout)
    before=$(get @center_panes)
    for o in @center @center_bg @center_layout @center_panes; do
        tmux set -uw -t "$win" $o
    done

    # Splitting the centered pane makes more floating panes. Note which side of
    # it they are on, to tile them the way they were split.
    top=$(tmux display -p -t "$pane" '#{pane_top}')
    floating=$(tmux list-panes -t "$win" -f '#{?pane_modal_flag,0,#{pane_floating_flag}}' \
        -F '#D #{pane_top}')

    tmux kill-pane -t "$bg"
    tmux join-pane -d -s "$pane" -t "$pane"
    echo "$floating" | while read -r id y; do
        is_new "$id" || continue
        if [ "$y" = "$top" ]; then dir=-h; else dir=-v; fi
        tmux join-pane -d $dir -s "$id" -t "$pane"
    done

    # join-pane alone loses the proportions if the window was resized.
    [ "$(panes)" = "$before" ] && tmux select-layout -t "$win" "$layout"
}

pane=$(get @center)
bg=$(get @center_bg)
# Never act without both: tmux takes an empty -t as "the current pane".
[ -n "$bg" ] || pane=

case $1 in
toggle)
    if [ -n "$pane" ]; then off; else on; fi ;;
fit)
    [ -n "$pane" ] || exit 0
    geometry
    tmux resize-pane -t "$bg" -x "$W" -y "$H"
    tmux resize-pane -t "$pane" -x $((w + 2)) -y $((H + 2))
    tmux move-pane -t "$pane" -X $x -Y -1 ;;
focus)
    [ -n "$pane" ] || exit 0
    case " $(panes)" in
    *" $pane "*)
        set -- $(ask '#D #{pane_modal_flag}')
        # A popup is a modal pane on top of everything: leave it alone.
        if [ "$1" != "$pane" ] && [ "$2" != 1 ]; then
            if is_new "$1"; then
                off    # the centered pane was split
            else
                # A floating pane of the user's own comes up when selected.
                [ "$1" = "$bg" ] || tmux move-pane -t "$1" -P back
                tmux select-pane -t "$pane"
            fi
        fi ;;
    *) off ;;    # the program has exited or the pane was killed
    esac ;;
esac
exit 0
