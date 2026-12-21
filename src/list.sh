## nt list - list note files under NT_DIR

# Get the working directory
local dir
dir="$(realpath "$(nt_dir)")"
if [[ ! -d "${dir}" ]]; then
  printf 'nt: notes directory not found: %s\n' "${dir}" >&2
  return 1
fi

local -a targets=()
if [[ -n "${args["expression"]:-}" ]]; then
  eval "targets=(${args["expression"]})"
fi

# A leading @book targets a subdirectory of NT_DIR
local book=""
if [[ "${#targets[@]}" -gt 0 && "${targets[0]}" == @* ]]; then
  book="${targets[0]#@}"
  if [[ -z "${book}" ]]; then
    printf 'nt: invalid book name: @\n' >&2
    return 1
  fi
  targets=("${targets[@]:1}")
fi

local expression=""
if [[ "${#targets[@]}" -eq 1 ]]; then
  expression="${targets[0]}"
elif [[ "${#targets[@]}" -gt 1 ]]; then
  local IFS=' '
  expression="${targets[*]}"
fi

local root="${dir}"
if [[ -n "${book}" ]]; then
  root="${dir}/${book}"
  if [[ ! -d "${root}" ]]; then
    printf 'nt: book not found: %s\n' "${book}" >&2
    return 1
  fi
fi

if [[ "${args["--replay"]}" == "1" ]]; then
  nt_replay_output "${root}" "${args["--absolute"]:-0}"
  return 0
fi

local no_match="${args["--no-match"]:-}"
if [[ -n "${no_match}" && -z "${expression}" ]]; then
  printf 'nt: --no-match requires an expression\n' >&2
  return 1
fi

# Get an array of note files
local -a files
mapfile -t files < <(nt_list_files "${deps["file_finder"]}" "${root}")
[[ "${#files[@]}" -eq 0 ]] && return 0

# Convert to paths relative to the targeted root
local -a paths
mapfile -t paths < <(realpath --relative-to="${root}" "${files[@]}")

# Filter byexpression
local -a matches
if [[ -n "${expression}" ]]; then
  local cmd_match=("${deps["matcher"]}")
  [[ -n "${no_match}" ]] && cmd_match+=(-v)
  cmd_match+=("${expression}")
  mapfile -t matches < <(printf '%s\n' "${paths[@]}" | "${cmd_match[@]}")
else
  matches=("${paths[@]}")
fi

# Print, filtering hidden files
local path
for path in "${matches[@]}"; do
  if [[ "${args["--hidden"]}" != "1" ]] && nt_is_hidden "${path}"; then
    continue
  fi

  if [[ "${args["--absolute"]}" == "1" ]]; then
    printf '%s\n' "$(realpath "${root}/${path}")"
  else
    printf '%s\n' "${path}"
  fi
done
