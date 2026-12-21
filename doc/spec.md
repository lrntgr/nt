# `nt` (aka. "Note Tracker") specification

## General

- `nt` is distributed as a single Bash script
- `nt` manages text notes (plain files)
- `nt` reuses standard command-line tools (e.g. `find`, `grep`, `cat`, `sed`), preferring modern alternatives when available (e.g. `fd`, `rg`, `bat`)
- `nt` stores all notes under a single root directory, `NT_DIR`, resolved in this order:
    1. `${NT_DIR}`, if set
    2. the nearest `.nt/` directory found by walking up from the current working directory
    3. an XDG-compliant location (e.g. `~/.local/share/nt/`)
- notes can be organized into books: subdirectories of `NT_DIR`; commands accept `@book` to target `${NT_DIR}/<book>`
- `nt` is organized into sub-commands, each with its own scope and options
    - each sub-command has a single-letter alias (e.g. `nt a` for `nt add`, `nt r` for `nt remove`)
    - options are long (`--foo-bar`); short aliases, when present, are lowercase single letters (`-f`)
    - negated options use `--no-foo-bar` and an uppercase short alias (`-F`)
    - options and behavior must be consistent across sub-commands
- every sub-command accepts `--replay`: it bypasses the filtering and picking phase and reuses the notes selected by the previous command
    - selection commands record the notes they end up operating on, whether picked with `fzf`, selected with `--all`, or auto-selected
    - replay state is scoped to the shell environment (identified by `NT_REPLAY_SESSION`, defaulting to the invoking shell process) so concurrent shells do not interfere
    - commands without a selection phase accept `--replay` as a no-op
    - `list` and `task list` with `--replay` print the replayed notes without filtering or reordering them

## `nt info`

Prints an overview of the notes directory, with alias `nt i`.

- prints the resolved `NT_DIR` path as `NT_DIR: <path>`
- prints the number of note files under `NT_DIR`, including hidden files, as `Notes: <count>`
- prints the number of task files under the `@task` book, including opened and closed tasks, as `Tasks: <count>`

## `nt list`

Lists all note files under `NT_DIR`. Defaults when `nt` is run without a sub-command.

- one note per line, in human-friendly order (alphabetical, with numeric ordering)
- a `@book` argument targets note files under `${NT_DIR}/<book>` instead of filtering
- paths are relative to `NT_DIR` by default, or relative to `${NT_DIR}/<book>` when `@book` is targeted; absolute with `--absolute`
- `--hidden` also includes hidden files (dotfiles)
- an optional expression, given directly or after `--`, filters the listing: only note files whose path matches the expression are shown
- `--no-match` (short `-M`) inverts the expression: only note files whose path does not match the expression are shown
- the expression is matched with `rg` when available, otherwise `grep`

## `nt show`

Prints the content of note files under `NT_DIR`, via `bat` or `cat`.

- uses `nt list` under the hood, forwarding `--absolute`, `--hidden`, `--no-match` (short `-M`), and the optional expression or `@book` (directly or after `--`)
- if more than one note is listed and `fzf` is available, picks notes with `fzf -m`; otherwise shows all listed notes
    - the `fzf` picker shows a preview via `nt show` unless `--no-preview` (short `-P`) is given
- `--all` skips `fzf` picking and shows every listed note
- renders content with `bat`, falling back to `cat`
    - `bat` only highlights content: no header, line numbers, or grid (`--style=plain`)
    - `.md` notes are highlighted as Markdown
    - `--no-bat` (short `-B`) forces `cat` instead of `bat`
- `--visual` shows notes with `${VISUAL}` (falling back to `${EDITOR}`) in read-only mode instead of `bat`/`cat`
- `--enclose` (short `-e`) wraps each note with a `=== <path> ===` header and a `===` footer

## `nt edit`

Edits note files under `NT_DIR`, using `${VISUAL}` or `${EDITOR}`.

- uses `nt list` under the hood, forwarding `--absolute`, `--hidden`, `--no-match` (short `-M`), and the optional expression or `@book` (directly or after `--`)
- if more than one note is listed and `fzf` is available, picks notes with `fzf -m`; otherwise selects all listed notes
    - the `fzf` picker shows a preview via `nt show` unless `--no-preview` (short `-P`) is given
- `--all` skips `fzf` picking and selects every listed note
- opens each picked note one at a time by default
- `--batch` (short `-b`) opens all picked notes at once

## `nt add`

Creates a new note file under `NT_DIR` and edits it with `${VISUAL}` or `${EDITOR}`.

- filename words are joined with `_` and end with `.md` unless `--no-markdown` (short `-M`) is given (e.g. `nt add foo bar toto` creates `foo_bar_toto.md`)
- a leading `@book` word selects and creates `${NT_DIR}/<book>` and is not part of the filename (e.g. `nt add @bar abc` creates `${NT_DIR}/bar/abc.md`)
- with no arguments, uses a UTC timestamp (e.g. `20261220_231105.md`); if that filename already exists, waits for the next second and retries
- arguments may be given directly or after `--`
- `--no-edit` (short `-E`) only creates the file, without opening the editor
- `new` is an alias for `nt add`

## `nt move`

Moves or renames note files under `NT_DIR`, with aliases `mv` and `m`.

- uses `nt list` under the hood, forwarding `--absolute`, `--hidden`, `--no-match` (short `-M`), and the optional expression or `@book` (directly or after `--`)
- if more than one note is listed and `fzf` is available, picks notes with `fzf -m`; otherwise selects all listed notes
    - the `fzf` picker shows a preview via `nt show` unless `--no-preview` (short `-P`) is given
- `--all` skips `fzf` picking and selects every listed note
- asks for a new filename for each picked note, prefilled with the current filename so pressing enter is a no-op
- relative new names resolve against the target book or the note's current directory
- `--to @book` moves notes into the given book directory (creating it if needed)
- `--raw` starts with an empty filename instead of the current name
- an empty filename or an unchanged destination is a no-op

## `nt remove`

Removes note files under `NT_DIR`, with aliases `rm` and `r`.

- uses `nt list` under the hood, forwarding `--absolute`, `--hidden`, `--no-match` (short `-M`), and the optional expression or `@book` (directly or after `--`)
- if more than one note is listed and `fzf` is available, picks notes with `fzf -m`; otherwise selects all listed notes
    - the `fzf` picker shows a preview via `nt show` unless `--no-preview` (short `-P`) is given
- `--all` skips `fzf` picking and selects every listed note
- asks for a Y/N confirmation before removing each picked note
- `--yes` (short `-y`) assumes positive confirmation
- removed notes are first copied to `${TMPDIR:-/tmp}/nt`, preserving their path relative to `NT_DIR`, then deleted
- prints a message with that directory when at least one note was removed
- `--quiet` (short `-q`) suppresses that output

## `nt task`

Manages task notes under the `@task` book (`${NT_DIR}/task`), creating it automatically when needed.

- task sub-commands have single-letter aliases: `l`, `a`, `e`, `b`, `t`, `m`, `s`, `r`, `c`, `x`, `o`
- `nt task add` (alias `nt task new`) creates a task note
- `nt task list` lists tasks under `@task`, forwarding `--absolute`, `--hidden`, `--no-match` (short `-M`), and the optional expression; it is the default when `nt task` is run without a sub-command
    - by default shows `TASK`, `STATUS`, `PRIORITY`, and `TAGS` columns
    - `--no-table` (short `-T`) prints plain note paths like `nt list`
    - excludes `CLOSED` tasks by default; `--closed` (short `-c`) includes them; `--only-closed` shows only `CLOSED` tasks
    - orders by status (`OPENED` before `CLOSED`), then priority descending, then filename
- task selection commands (`show`, `edit`, `bump`, `tag`, `move`, `remove`, `check`) pick from `nt task list`: table rows by default so `fzf` displays and searches status, priority, and tags, or plain paths with `--no-table` (short `-T`); they exclude `CLOSED` tasks unless `--closed` (short `-c`) is given, and `--only-closed` selects only `CLOSED` tasks
- `nt task show` behaves like `nt show @task`, forwarding show options
- `nt task edit` behaves like `nt edit @task`, forwarding edit options
- `nt task bump` (short `nt task b`) raises or lowers the priority of picked tasks by an optional amount (default `+10`, negative allowed) and an optional filter expression; prints `<task>: bumped to <priority>` per task
- `nt task tag` (short `nt task t`) adds or removes tags on picked tasks: `+tag` adds a tag, `-tag` removes it if present, followed by an optional filter expression; prints `<task>: tags <tags>` per task
- `nt task move` (aliases `nt task mv` and `nt task m`) behaves like `nt move @task`, forwarding move options
- `nt task close` (short `nt task x`) picks from `nt task list --no-table` (non-closed tasks) and sets their status to `CLOSED`, asking for Y/N confirmation per task unless `--yes` (short `-y`) is given; prints `<task>: closed` per task
- `nt task open` (short `nt task o`) picks from `nt task list --no-table --only-closed`, sets the selected task statuses to `OPENED`, and prints `<task>: opened` per task
- `nt task check` validates the YAML header of each picked task, checking delimiters and non-empty `status` and `priority` fields; prints `<task>: ok` or `<task>: KO` for each, returns `0` only if all are valid, and prints error details to stderr otherwise
    - `--fix` (short `-f`) adds missing header delimiters and mandatory fields with default values (`status: OPENED`, `priority: 50`)
- `nt task remove` (aliases `nt task rm` and `nt task r`) behaves like `nt remove @task`, forwarding remove options
- the `fzf` preview for `nt task show`, `nt task edit`, `nt task move`, and `nt task remove` omits the YAML metadata header unless `--preview-metadata` is given
- `nt task add` behaves like `nt add @task`, creating the note with a YAML metadata header:
    - named tasks are prefixed with a UTC timestamp (e.g. `<DATE>_foo_bar.md`); `--no-date` (short `-D`) omits the prefix
    - `status: OPENED` and `priority: 50` are mandatory defaults
    - `tags:` is left empty initially; tags can be set inline (`tags: foo,bar`) or as a YAML list
    - `--no-edit` (short `-E`) only creates the task file, without opening the editor
