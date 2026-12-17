## nt task open - open task notes under the @task book

export NT_TASK_SELECT=1
export NT_TASK_NO_TABLE=1
export NT_TASK_ONLY_CLOSED=1
args["expression"]="@task ${args["expression"]:-}"

local output
output="$(nt_select_notes)" || return 1
[[ -z "${output}" ]] && return 0

local -a picked
mapfile -t picked <<<"${output}"

local -r task_dir="$(nt_root_dir)"
local path fullpath display
for path in "${picked[@]}"; do
  fullpath="$(nt_note_path "${path}" "${task_dir}")" || return 1
  display="$(realpath --relative-to="${task_dir}" "${fullpath}")" || return 1
  nt_task_set_status "${fullpath}" "OPENED" || return 1
  printf '%s: opened\n' "${display}"
done
