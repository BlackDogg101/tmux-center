# tmux-center

Center a tmux pane on a wide screen: `prefix + z` puts the active pane in the
middle with blank space on both sides, `prefix + z` again puts everything back.
It takes the place of the normal zoom on that key.

It works with one pane or several. While a pane is centered the other panes are
hidden, and afterwards the split comes back as it was. No extra windows,
sessions or shells are opened.

While centered:

- the cursor stays in the centered pane;
- splitting it brings back the normal layout, with the new pane next to it;
- if its program exits, the centered view goes away with it;
- in a window narrower than the pane, the pane fills the whole window.

## Requirements

A tmux with floating panes. Tested on `next-3.9`.

## Install

With [tpm](https://github.com/tmux-plugins/tpm):

```tmux
set -g @plugin 'BlackDogg101/tmux-center'
```

Or clone the repository and add to `tmux.conf`:

```tmux
run-shell '/path/to/tmux-center/tmux-center.tmux'
```

## Options

| Option          | Default | Description                      |
| --------------- | ------- | -------------------------------- |
| `@center-key`   | `z`     | key after the prefix             |
| `@center-width` | `103`   | width of the pane, in columns    |
