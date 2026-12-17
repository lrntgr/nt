## nt add - create and edit a note file under NT_DIR

# Resolve paths relative to NT_DIR
local -r dir="$(realpath "$(nt_dir)")"
if [[ ! -d "${dir}" ]]; then
  printf 'nt: notes directory not found: %s\n' "${dir}" >&2
  return 1
fi

# Resolve the editor command before creating the note (unless --no-edit)
local -a nt_editor=()
if [[ "${args["--no-edit"]}" != "1" ]]; then
  nt_editor_init || return 1
fi

# Build the note filename from the given words or a UTC timestamp
local suffix=".md"
[[ "${args["--no-markdown"]}" == "1" ]] && suffix=""

local filename path
if [[ -n "${args["name"]:-}" ]]; then
  local -a words=()
  eval "words=(${args["name"]})"
  local IFS=_
  filename="${words[*]}${suffix}"
  path="${dir}/${filename}"
else
  # Wait for the next second when the timestamp filename already exists
  while :; do
    filename="$(date -u +%Y%m%d_%H%M%S)${suffix}"
    path="${dir}/${filename}"
    [[ ! -e "${path}" ]] && break
    sleep 1
  done
fi

# Create the note if needed, then edit it unless --no-edit
touch -- "${path}" || return 1
if [[ "${args["--no-edit"]}" != "1" ]]; then
  "${nt_editor[@]}" "${path}"
fi
