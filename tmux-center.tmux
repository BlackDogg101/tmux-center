#!/bin/sh
# Entry point for tpm: binds the toggle key and, with @center-default, sets the
# hooks that center lone panes.
dir=$(cd "$(dirname "$0")" && pwd)
key=$(tmux show -gqv @center-key)
tmux bind "${key:-z}" run-shell "'$dir/scripts/center.sh' toggle '#{window_id}'"

default=$(tmux show -gqv @center-default)

# A fixed array index leaves the user's hooks on the same events alone.
hook() {    # event, mode
    if [ "$default" = true ]; then
        tmux set-hook -g "$1[1033]" \
            "run-shell -b \"'$dir/scripts/center.sh' $2 '#{hook_window}'\""
    else
        tmux set-hook -gu "$1[1033]"
    fi
}
hook window-created new
hook window-layout-changed auto

# A tmux-resurrect hook holds a single command: one set by the user stays.
unclaimed() {    # hook, mode
    v=$(tmux show -gqv "@resurrect-hook-$1")
    [ -z "$v" ] || [ "$v" = "'$dir/scripts/center.sh' $2" ]
}
resurrect() {    # hook, mode
    if [ "$default" = true ]; then
        tmux set -g "@resurrect-hook-$1" "'$dir/scripts/center.sh' $2"
    else
        tmux set -gu "@resurrect-hook-$1"
    fi
}
unclaimed post-save-layout save && resurrect post-save-layout save
# Half of the restore pair would be worse than none.
if unclaimed pre-restore-all pre-restore && unclaimed post-restore-all post-restore; then
    resurrect pre-restore-all pre-restore
    resurrect post-restore-all post-restore
fi
exit 0
