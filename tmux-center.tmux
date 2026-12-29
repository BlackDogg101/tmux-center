#!/bin/sh
# Entry point for tpm: binds the toggle key.
dir=$(cd "$(dirname "$0")" && pwd)
key=$(tmux show -gqv @center-key)
tmux bind "${key:-z}" run-shell "'$dir/scripts/center.sh' toggle '#{window_id}'"
