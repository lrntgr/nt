#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

setup() {
  NT="$(realpath "${BATS_TEST_DIRNAME}/../nt")"
  NT_DIR="$(realpath "$(mktemp -d)")"
  export NT_DIR
}

teardown() {
  rm -rf "${NT_DIR}"
}

note() {
  local path="${NT_DIR}/${1}"
  mkdir -p "$(dirname "${path}")"
  : >"${path}"
}

@test "lists notes recursively in human-friendly order" {
  note b.md
  note a.md
  note note10.md
  note note2.md
  note sub/c.md

  run -0 "${NT}" list
  [ "${output}" = "$(printf '%s\n' a.md b.md note2.md note10.md sub/c.md)" ]
}

@test "excludes hidden files by default" {
  note a.md
  note .hidden.md
  note sub/.secret.md

  run -0 "${NT}" list
  [ "${output}" = "a.md" ]
}

@test "includes hidden files with --hidden" {
  note a.md
  note .hidden.md
  note sub/.secret.md

  run -0 "${NT}" list --hidden
  [ "${output}" = "$(printf '%s\n' .hidden.md a.md sub/.secret.md)" ]
}

@test "prints absolute paths with --absolute" {
  note a.md
  note sub/b.md

  run -0 "${NT}" list --absolute
  [ "${output}" = "$(printf '%s\n' "${NT_DIR}/a.md" "${NT_DIR}/sub/b.md")" ]
}

@test "targets a book directory with @book" {
  note book/one.md
  note book/sub/two.md
  note other.md

  run -0 "${NT}" list @book
  [ "${output}" = "$(printf '%s\n' one.md sub/two.md)" ]
}

@test "filters notes with an expression after --" {
  note foo.md
  note bar.md

  run -0 "${NT}" list -- foo
  [ "${output}" = "foo.md" ]
}

@test "filters notes with a @book and expression" {
  note book/foo.md
  note book/bar.md

  run -0 "${NT}" list @book -- foo
  [ "${output}" = "foo.md" ]
}

@test "inverts the filter with --no-match" {
  note foo.md
  note bar.md
  note baz.md

  run -0 "${NT}" list --no-match -- foo
  [ "${output}" = "$(printf '%s\n' bar.md baz.md)" ]
}

@test "returns an error when --no-match has no expression" {
  note foo.md

  run -1 "${NT}" list --no-match
  [ "${output}" = "nt: --no-match requires an expression" ]
}

@test "returns an error when the book does not exist" {
  run -1 "${NT}" list @missing
  [ "${output}" = "nt: book not found: missing" ]
}

@test "defaults to list when no sub-command is given" {
  note b.md
  note a.md

  run -0 "${NT}"
  [ "${output}" = "$(printf '%s\n' a.md b.md)" ]
}

@test "lists nothing in an empty directory" {
  run -0 "${NT}" list
  [ -z "${output}" ]
}
