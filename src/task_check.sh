## nt task check - check task note headers under the @task book

# Target the @task book for selection
export NT_TASK_SELECT=1
[[ "${args["--closed"]}" == "1" ]] && export NT_TASK_CLOSED=1
[[ "${args["--only-closed"]}" == "1" ]] && export NT_TASK_ONLY_CLOSED=1
[[ "${args["--no-table"]}" == "1" ]] && export NT_TASK_NO_TABLE=1
args["expression"]="@task ${args["expression"]:-}"

local output
output="$(nt_select_notes)" || return 1
[[ -z "${output}" ]] && return 0

local -a picked
mapfile -t picked <<<"${output}"

local -r notes_dir="$(realpath "$(nt_dir)")"
local -r task_dir="$(nt_root_dir)"
local failures=0
local path fullpath display
for path in "${picked[@]}"; do
  fullpath="$(nt_note_path "${path}" "${task_dir}")" || return 1
  display="$(realpath --relative-to="${notes_dir}" "${fullpath}")" || return 1

  if [[ "${args["--fix"]}" == "1" ]]; then
    if nt_task_check_file "${fullpath}" "${display}" 2>/dev/null; then
      continue
    fi
    nt_task_fix_file "${fullpath}" || return 1
  fi

  if ! nt_task_check_file "${fullpath}" "${display}"; then
    failures=$((failures + 1))
  fi
done

[[ "${failures}" -eq 0 ]]
