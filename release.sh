#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

dry_run=0
[[ "${DRY_RUN:-}" == "1" ]] && dry_run=1
while [[ $# -gt 0 ]]; do
  case "$1" in
  --dry-run | -n)
    dry_run=1
    shift
    ;;
  --)
    shift
    ;;
  *)
    printf 'release: unknown argument: %s\n' "$1" >&2
    exit 1
    ;;
  esac
done

run() {
  local output=""
  if [[ "${1:-}" == "--output" ]]; then
    output="${2}"
    shift 2
  fi

  if [[ "${dry_run}" == "1" ]]; then
    printf '[dry-run]'
    printf ' %q' "$@"
    [[ -n "${output}" ]] && printf ' > %q' "${output}"
    printf '\n'
  elif [[ -n "${output}" ]]; then
    "$@" >"${output}"
  else
    "$@"
  fi
}

for tool in git git-cliff gh sha256sum; do
  if ! command -v "${tool}" >/dev/null 2>&1; then
    printf 'release: missing required command: %s\n' "${tool}" >&2
    exit 1
  fi
done

if [[ ! -f nt ]]; then
  printf 'release: nt script not found\n' >&2
  exit 1
fi

# Deduce the next semver version from conventional commits since the last tag
CLIFF_BUMP_CMD=(git-cliff --bumped-version)
latest_tag="$(git describe --tags --abbrev=0 2>/dev/null || true)"
if [[ "${latest_tag}" =~ ^v?0\. ]]; then
  # Promote the first official release from a 0.x baseline to 1.0.0
  CLIFF_BUMP_CMD+=(--bump major)
fi
if [[ "${dry_run}" == "1" ]]; then
  run "${CLIFF_BUMP_CMD[@]}"
fi
version="$("${CLIFF_BUMP_CMD[@]}")"
if [[ -z "${version}" ]]; then
  printf 'release: could not determine version\n' >&2
  exit 1
fi
plain_version="${version#v}"
branch="$(git rev-parse --abbrev-ref HEAD)"
if [[ "${branch}" == "HEAD" ]]; then
  printf 'release: cannot release from a detached HEAD\n' >&2
  exit 1
fi

# Generate the release notes for the unreleased changes before tagging
CLIFF_NOTES_CMD=(git-cliff --unreleased --tag "${version}" --strip all --output RELEASE.md)
run "${CLIFF_NOTES_CMD[@]}"

# Update the version in the source and regenerate the script
current_version="$(sed -n 's/^version: //p' src/bashly.yml | head -n1)"
if [[ "${current_version}" != "${plain_version}" ]]; then
  VERSION_CMD=(sed -i -E "s/^version: .*/version: ${plain_version}/" src/bashly.yml)
  run "${VERSION_CMD[@]}"
fi

GENERATE_CMD=(bashly generate)
run "${GENERATE_CMD[@]}"

# Produce the checksum for the released script
SHA_CMD=(sha256sum nt)
run --output nt.sha256 "${SHA_CMD[@]}"

# Commit the version bump before tagging
if [[ "${current_version}" != "${plain_version}" ]]; then
  ADD_CMD=(git add src/bashly.yml)
  run "${ADD_CMD[@]}"

  COMMIT_CMD=(git commit -m "build: release ${version}")
  run "${COMMIT_CMD[@]}"
fi

# Create and push the release tag and its commit
TAG_CMD=(git tag -a "${version}" -m "${version}")
run "${TAG_CMD[@]}"

PUSH_BRANCH_CMD=(git push origin "${branch}")
run "${PUSH_BRANCH_CMD[@]}"

PUSH_TAG_CMD=(git push origin "${version}")
run "${PUSH_TAG_CMD[@]}"

# Publish the GitHub release with the script, checksum, and release notes
GH_CMD=(gh release create "${version}" --verify-tag --title "${version}" --notes-file RELEASE.md nt nt.sha256)
run "${GH_CMD[@]}"
