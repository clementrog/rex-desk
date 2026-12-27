# rex-desk

A watcher on top, a question under it. In [Rex](https://www.superlogical.com/rex/), open the command palette and run "Open a Desk…": the top pane finds things that need you, the bottom one shows them one at a time, and you answer with one key.

![Rex with a watcher on top and, under it, the question "Use this join for "yu"?" with the word drawn twice and 3 keys](desk.png)

| Key | What it does |
|---|---|
| `y` | Yes |
| `n` | No |
| `s` | Later, back to the end of the line |
| `u` | Undo, when it can be undone |

Every key acts at once and nothing moves: the next result is there as you press. `yes` and `no` start a quarter of a second later, so a sentence typed in this pane by mistake decides nothing. A key held down counts once.

## Install

You need Rex on macOS and Python 3, which comes with git on a Mac. In a Rex tab:

```sh
git clone https://github.com/clementrog/rex-desk ~/.config/rex/plugins/desk
printf '\nrequire("plugins.desk").setup()\n' >> ~/.config/rex/init.lua
rex config reload
```

If you look at another machine's sessions in Rex, install it on both. The desks you see are the ones of the machine that has the session.

## The desks that come with it

**Screenshots.** The ones that pile up on your Mac, oldest first. `n` puts one in the Trash, `u` brings it back. It needs nothing else, so start here. macOS may ask if Rex can read your Desktop.

**Replies on X.** Claude Code looks at who wrote to you every 30 minutes and drafts an answer. `y` opens X with the draft filled in. It never posts: you do. It needs Claude Code (`claude`) and Grok's command line (`grok`), which reads X on your Grok plan. The first time, it makes `~/.config/rex-desk/replies.md`: put your handle in it, and how you write.

## Make your own

A desk is a folder in `~/.config/rex/desks`, with scripts in any language:

| File | When it runs |
|---|---|
| `watch` | On top, as long as the desk is open |
| `yes` | When you press `y`, with the result as JSON on stdin |
| `no` | When you press `n`. Optional |
| `undo` | When you press `u` after either. Optional |
| `quiet` | In the bottom pane while nothing waits. Optional |
| `desk.json` | The words on screen: `title`, `yes`, `no`, `one`, `many`. Optional |

If you write them from scratch, make them executable with `chmod +x`. The watcher hands over a result with `desk add`:

```sh
desk add <<'END'
title: Reply to @ada?
note: 2 hours ago
text: same, i gave up on day 2
quote: does anybody finish advent of code?
END
```

Then `y` runs your `yes` with that result. To start from something that works, copy one:

```sh
mkdir -p ~/.config/rex/desks
cp -r ~/.config/rex/plugins/desk/desks/screenshots ~/.config/rex/desks/my-desk
```

`~/.config/rex/plugins/desk/bin/desk --help` has the rest: pictures, what waits, taking a result back.

Made one? Open a pull request that adds its folder to `desks/`, with your name in a comment at the top of its `watch`.

## What to know

- A result is only text and pictures. The commands are the ones in the desk's folder, so what a watcher finds can't bring its own
- What you see is what your script gets. Hidden characters are removed when a result arrives, a result that changes cancels your key, and `y` waits until all of it fits in the pane
- The replies desk reads what strangers write, so Claude gets 4 commands there and can't open files, write or browse. Your own Claude Code settings still count: if they allow every command, they do here too
- If the desk closes while a `yes` runs, the result comes back and tells you to check first
- What waits and what you decided stay in `~/.local/state/rex-desk`, on your Mac

## Uninstall

Remove the `require("plugins.desk")` line from `~/.config/rex/init.lua`, then run `rm -rf ~/.config/rex/plugins/desk ~/.local/state/rex-desk` and `rex config reload`.

## About

Made by [Clément Rog](https://clementrog.com). Not affiliated with Superlogical. MIT license.
