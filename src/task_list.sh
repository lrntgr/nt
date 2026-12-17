## nt task list - list task notes under the @task book

if [[ "${args["--no-table"]}" == "1" ]]; then
  nt_task_command list
  return
fi

# Fetch the filtered task paths, then render status and priority columns
local output
output="$(nt_task_command list)" || return 1
[[ -z "${output}" ]] && return 0

local -a paths
mapfile -t paths <<<"${output}"

local -r dir="$(realpath "$(nt_dir)")/task"
printf '%-10s %-8s %s\n' "STATUS" "PRIORITY" "TASK"

local path fullpath metadata status priority
for path in "${paths[@]}"; do
  fullpath="$(nt_note_path "${path}" "${dir}")" || return 1
  metadata="$(nt_task_metadata "${fullpath}")" || return 1
  IFS=$'\t' read -r status priority <<<"${metadata}"
  printf '%-10s %-8s %s\n' "${status}" "${priority}" "${path}"
done
