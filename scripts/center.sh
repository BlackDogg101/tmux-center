#!/bin/sh
# Usage: center.sh toggle|fit|focus|new|auto <window_id>
#        center.sh save <state_file>|pre-restore|post-restore
#   toggle  center the active pane of the window, or put it back
#   fit     adjust the sizes after the window was resized (hook)
#   focus   keep the cursor in the centered pane (hook)
#   new     a window was created (@center-default hook)
#   auto    center a lone pane (@center-default hook)
#   off, save, pre-restore, post-restore  tmux-resurrect (@center-default hooks)
#
# The centered pane is lifted out of the layout and floated on top of an empty
# floating pane, which covers the whole window and hides everything else.

# Anything run-shell prints ends up on top of the user's screen.
exec >/dev/null 2>&1

win=$2
WIDTH=$(tmux show -gqv @center-width)
WIDTH=${WIDTH:-103}
BG_TITLE=tmux-center-background    # tells it apart in a tmux-resurrect file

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
    bg=$(tmux new-pane -d -t "$win" -T "$BG_TITLE" -B none \
        -x 100% -y 100% -X 0 -Y 0 -P -F '#D' '') || return
    if ! tmux break-pane -W -s "$pane" -x $((w + 2)) -y $((H + 2)) -X $x -Y -1; then
        tmux kill-pane -t "$bg"
        return 1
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

    case " $(panes)" in
    *" $pane "*) ;;
    *)  # It has exited or was moved to another window. swap-pane leaves a
        # floating pane here in its place: tile that one.
        tmux kill-pane -t "$bg"
        for id in $(tmux list-panes -t "$win" \
            -f '#{?pane_modal_flag,0,#{pane_floating_flag}}' -F '#D'); do
            case " $before" in
            *" $id "*) ;;
            *) tmux join-pane -d -s "$id" -t "$id" ;;
            esac
        done
        # break-pane leaves it floating, alone in a window of its own.
        [ "$(tmux display -p -t "$pane" '#{window_panes} #{pane_floating_flag}')" = '1 1' ] &&
            tmux join-pane -d -s "$pane" -t "$pane"
        return ;;
    esac

    # Splitting the centered pane makes more floating panes. Note which side of
    # it they are on, to tile them the way they were split.
    top=$(tmux display -p -t "$pane" '#{pane_top}')

    tmux kill-pane -t "$bg"
    tmux join-pane -d -s "$pane" -t "$pane"
    # Listed only now, and twice: a split may land while this is running.
    for pass in 1 2; do
        tmux list-panes -t "$win" -f '#{?pane_modal_flag,0,#{pane_floating_flag}}' \
            -F '#D #{pane_top}' |
        while read -r id y; do
            is_new "$id" || continue
            if [ "$y" = "$top" ]; then dir=-h; else dir=-v; fi
            tmux join-pane -d $dir -s "$id" -t "$pane"
        done
    done

    # join-pane alone loses the proportions if the window was resized.
    [ "$(panes)" = "$before" ] && tmux select-layout -t "$win" "$layout"
}

fit() {
    geometry
    tmux resize-pane -t "$bg" -x "$W" -y "$H"
    tmux resize-pane -t "$pane" -x $((w + 2)) -y $((H + 2))
    tmux move-pane -t "$pane" -X $x -Y -1
}

# The pane or its background is gone, or a pane appeared without taking the
# cursor (split-window -d).
stale() {
    now=" $(panes)"
    for p in $pane $bg; do
        case $now in *" $p "*) ;; *) return 0 ;; esac
    done
    for p in $(tmux list-panes -t "$win" -f '#{?pane_modal_flag,0,1}' -F '#D'); do
        is_new "$p" && return 0
    done
    return 1
}

# A restore is running. The mark is its pid, so one that died does not stick.
restoring() {
    p=$(tmux show -gqv @center_restoring)
    [ -n "$p" ] && kill -0 "$p"
}

# With @center-default a lone pane is centered. @center_keep marks the windows
# where that applies: not those older than the option, nor those where the key
# brought the pane back to full width.
auto() {
    if [ -n "$pane" ]; then
        stale && off
        return
    fi
    [ "$(get @center_keep)" = 1 ] || return
    restoring && return
    [ "$(ask '#{window_panes} #{pane_floating_flag}')" = '1 0' ] || return
    # A failure must not be retried: the hooks would go round forever.
    on || { tmux set -uw -t "$win" @center_keep; return; }
    # The window may have been split, emptied or resized in the meantime.
    if [ "$(ask '#{window_panes}')" = 2 ] && ! stale; then fit; else off; fi
}

# Take the backgrounds out of the file tmux-resurrect has just written and give
# their windows the plain layout, so a restore brings back no extra panes.
save() {
    t=$(printf '\t')
    new=$({
        tmux list-windows -a -f '#{@center}' \
            -F "layout$t#{session_name}$t#{window_index}$t#{@center_layout}"
        cat "$1"
    } | awk -F '\t' -v OFS='\t' -v bg="$BG_TITLE" '
        $1 == "layout" { layout[$2, $3] = $4; next }
        $1 == "pane" && $7 == bg { cut[$2, $3] = 1; next }
        $1 == "window" && ($2, $3) in cut {
            $7 = (($2, $3) in layout) ? layout[$2, $3] : "tiled"
        }
        1')
    [ -n "$new" ] && printf '%s\n' "$new" >"$1"
}

each_window() {
    for id in $(tmux list-windows -a -F '#{window_id}'); do "$0" "$1" "$id"; done
}

# tmux-resurrect works on the whole server, not on one window.
case $1 in
save)
    save "$2"
    exit 0 ;;
pre-restore)    # restore must find plain windows, and they must stay plain
    tmux set -g @center_restoring "$PPID"
    each_window off
    exit 0 ;;
post-restore)
    tmux set -gu @center_restoring
    each_window auto
    exit 0 ;;
esac

[ -n "$win" ] || exit 0
# Hooks run side by side: take turns, one window at a time.
tmux wait-for -L "center$win"
trap 'tmux wait-for -U "center$win"' EXIT

pane=$(get @center)
bg=$(get @center_bg)
# Never act without both: tmux takes an empty -t as "the current pane".
[ -n "$bg" ] || pane=

case $1 in
toggle)
    if [ -n "$pane" ]; then
        # Full width by hand on a lone pane (and its background) stays so.
        [ "$(ask '#{window_panes}')" = 2 ] && tmux set -uw -t "$win" @center_keep
        off
    else
        [ "$(ask '#{window_panes}')" = 1 ] &&
            [ "$(tmux show -gqv @center-default)" = true ] &&
            tmux set -w -t "$win" @center_keep 1
        on
    fi ;;
off)
    [ -n "$pane" ] && off ;;
new)
    tmux set -w -t "$win" @center_keep 1
    auto ;;
auto)
    auto ;;
fit)
    [ -n "$pane" ] || exit 0
    # tmux 3.8 cannot shrink a window that has no tiled pane, and reports a
    # resize on every attempt, so this hook would run forever: tile the
    # background, it covers the window just the same.
    [ -n "$(tmux list-panes -t "$win" -f '#{?pane_floating_flag,0,1}' -F x)" ] ||
        tmux join-pane -d -s "$bg" -t "$bg"
    fit ;;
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
