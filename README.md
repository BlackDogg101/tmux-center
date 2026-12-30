# tmux-center

Center a tmux pane on a wide screen, with blank space on both sides.

![Centering a tmux pane with prefix + z](assets/demo.gif)

## Install

Requires tmux 3.8 or newer.

With [tpm](https://github.com/tmux-plugins/tpm), add to `~/.tmux.conf` and press `prefix + I`:

```tmux
set -g @plugin 'BlackDogg101/tmux-center'
```

Without tpm, clone the repository:

```sh
git clone https://github.com/BlackDogg101/tmux-center ~/.tmux/plugins/tmux-center
```

Then add to `~/.tmux.conf` and reload it:

```tmux
run-shell ~/.tmux/plugins/tmux-center/tmux-center.tmux
```

## Usage

- `prefix + z` centers the active pane and hides the others.
- `prefix + z` again puts everything back.

It takes the place of tmux's own zoom on that key.

## Settings

Put these above the line that loads the plugin (with tpm, above the line that runs tpm):

```tmux
set -g @center-default true  # new windows start centered; prefix + z: full width (default: off)
set -g @center-width 103     # width of the centered pane in columns (default: 103)
```

## License

[MIT](LICENSE)
