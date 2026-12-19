## nt task bump - raise or lower task priorities under the @task book

# Parse optional amount followed by optional filter expression
local -a tokens=("${other_args[@]}")
local amount=10
if [[ "${#tokens[@]}" -gt 0 ]]; then
  if [[ "${tokens[0]}" =~ ^-[0-9]+$ ]]; then
    amount=$((-10#${tokens[0]#-}))
    tokens=("${tokens[@]:1}")
  elif [[ "${tokens[0]}" =~ ^\+?[0-9]+$ ]]; then
    amount=$((10#${tokens[0]#+}))
    tokens=("${tokens[@]:1}")
  fi
fi

local -a filter_args=()
local word
for word in "${tokens[@]}"; do
  printf -v word '%q' "${word}"
  filter_args+=("${word}")
done
args["expression"]="@task ${filter_args[*]}"

export NT_TASK_SELECT=1
[[ "${args["--closed"]}" == "1" ]] && export NT_TASK_CLOSED=1
[[ "${args["--only-closed"]}" == "1" ]] && export NT_TASK_ONLY_CLOSED=1
[[ "${args["--no-table"]}" == "1" ]] && export NT_TASK_NO_TABLE=1
export NT_PREVIEW_METADATA=0
[[ "${args["--preview-metadata"]}" == "1" ]] && export NT_PREVIEW_METADATA=1

local output
output="$(nt_select_notes)" || return 1
[[ -z "${output}" ]] && return 0

local -a picked
mapfile -t picked <<<"${output}"

local -r task_dir="$(nt_root_dir)"
local path fullpath display metadata status priority new_priority
for path in "${picked[@]}"; do
  fullpath="$(nt_note_path "${path}" "${task_dir}")" || return 1
  display="$(realpath --relative-to="${task_dir}" "${fullpath}")" || return 1
  metadata="$(nt_task_metadata "${fullpath}")" || return 1
  IFS=$'\t' read -r status priority _tags <<<"${metadata}"
  [[ "${priority}" =~ ^-?[0-9]+$ ]] || priority=0
  new_priority=$((priority + amount))
  nt_task_set_field "${fullpath}" "priority" "${new_priority}" || return 1
  printf '%s: bumped to %s\n' "${display}" "${new_priority}"
done
