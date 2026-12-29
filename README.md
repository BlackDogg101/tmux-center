# tmux-center

Center a tmux pane on a wide screen: `prefix + z` puts it in the middle with
empty margins on both sides, `prefix + z` again puts it back.

Works on windows with one pane. With several panes the key zooms as usual.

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

Tested on tmux `next-3.9`.
