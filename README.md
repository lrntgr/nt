# Note Tracker

`nt` (_ie. note tracker_) is a command-line tool to manage text notes.

It's just a bit of Bash glue putting popular tools together:
- `fd` to locate notes (_or `find` as fallback)
- `rg` to parse notes (_or `grep` as fallback)
- `bat` to display notes (_or `cat` as fallback_)
- `fzf` to interactively fuzzy-find and pick (_optional, but a game changer_)
- `sed` to manipulate notes
- your `${EDITOR}` to edit notes

## Usage

`nt` is provided as a single Bash script: just run it.

It operates in the `${NT_DIR}` directory, defaulting to an XDG-compliant location
(eg. '~/.local/share/nt/').

## Tooling

`nt` is built with [Bashly](https://bashly.dev/), tested with
[`bats`](https://bats-core.readthedocs.io/en/stable/).  
The project itself is managed with [`mise`](https://mise.jdx.dev/).

## Inspiration

- [jn](https://github.com/joereynolds/jn): very (_very_) similar, written in Nim
- [tatr](https://github.com/tsoding/tatr): great task format, written in C
