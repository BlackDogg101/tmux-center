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

## Centered by default

With `@center-default` on, a window that has a single pane is centered without
pressing anything. Set it before the line that loads the plugin:

```tmux
set -g @center-default true
```

- new windows and sessions start centered, and so does a pane broken out into a
  window of its own;
- splitting gives the normal layout, and when one pane is left it is centered
  again;
- `prefix + z` on a lone pane gives it the full width, and it stays that way in
  that window until you press the key again;
- a window with several panes is never centered by itself;
- windows that were open when the option was switched on are left alone.

To switch it off, set the option to `false` and reload the config.

Things to know, since most windows are centered this way:

- tmux cannot join a pane into a centered window: press `prefix + z` first;
- splitting a centered pane ignores the `-b` and `-l` flags of `split-window`,
  and `-h -f` splits top and bottom instead of side by side.

### tmux-resurrect

With the option on, the plugin also sets the `post-save-layout`,
`pre-restore-all` and `post-restore-all` hooks of
[tmux-resurrect](https://github.com/tmux-plugins/tmux-resurrect). Saved files
then hold the plain layouts without the background panes, and a restore brings
back no extra shells. After a restore every single-pane window is centered, also
one where you had turned centering off. With the option off nothing is hooked,
and a window saved while centered keeps its background pane in the file.

A hook you have set yourself is not replaced. To use both, append the plugin's
command to yours:

```tmux
set -g @resurrect-hook-pre-restore-all 'your-command; /path/to/tmux-center/scripts/center.sh pre-restore'
set -g @resurrect-hook-post-restore-all 'your-command; /path/to/tmux-center/scripts/center.sh post-restore'
set -g @resurrect-hook-post-save-layout 'your-command; /path/to/tmux-center/scripts/center.sh save'
```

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

| Option            | Default | Description                                |
| ----------------- | ------- | ------------------------------------------ |
| `@center-key`     | `z`     | key after the prefix                       |
| `@center-width`   | `103`   | width of the pane, in columns              |
| `@center-default` | off     | `true`: a single pane is centered at once  |
