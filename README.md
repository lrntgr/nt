# Note Tracker

`nt` (_ie. note tracker_) is a command-line tool to manage text notes.

It's just a bit of Bash glue putting popular tools together:
- `fd` to locate notes (_or `find` as fallback_)
- `rg` to parse notes (_or `grep` as fallback_)
- `bat` to display notes (_or `cat` as fallback_)
- `fzf` to interactively fuzzy-find and pick (_optional, but a game changer_)
- `sed` to manipulate notes
- your `${VISUAL}`/`${EDITOR}` to edit notes

## Usage

`nt` is provided as a single Bash script: just run it.

It operates in the `${NT_DIR}` directory, defaulting to an XDG-compliant location
(eg. '~/.local/share/nt/').

## What it does

Notes are just plain files in a directory you control: `${NT_DIR}`,
defaulting to an XDG-friendly place like `~/.local/share/nt/`.
You can keep everything together or organize things into books (`@book`).

With a handful of short commands, `nt` lets you:

- browse, show, edit, move, and remove notes, using `fzf` with a live preview
  when there are several matches
- filter notes by path and include hidden files when you need them
- create tasks in a dedicated `@task` book, with priorities, tags, and
  opened/closed states
- bump priorities, add or remove tags, check task files, and get a quick
  overview with `nt info`
- replay the notes you picked last time with `--replay`, so you can chain
  commands without picking again

Removed notes are carefully copied to `${TMPDIR:-/tmp}/nt` before deletion,
so an accidental pick is easy to undo.

A tiny taste:

```sh
nt show                 # pick notes with fzf and read them
nt edit --replay        # edit those same notes without picking again
nt add ideas.md         # create and edit a note
nt task add fix the bug # add a task with sensible defaults
nt task bump 10         # raise selected task priorities
nt info                 # where are my notes, and how many are there?
```

## Tooling

`nt` is built with [Bashly](https://bashly.dev/), tested with
[`bats`](https://bats-core.readthedocs.io/).  
The project itself is managed with [`mise`](https://mise.jdx.dev/).

## Inspiration

- [jn](https://github.com/joereynolds/jn): very (_very_) similar, written in Nim
- [tatr](https://github.com/tsoding/tatr): great task format, written in C
