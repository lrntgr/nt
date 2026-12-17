## nt task close - close task notes under the @task book

export NT_TASK_SELECT=1
export NT_TASK_NO_TABLE=1
args["expression"]="@task ${args["expression"]:-}"

local output
output="$(nt_select_notes)" || return 1
[[ -z "${output}" ]] && return 0

local -a picked
mapfile -t picked <<<"${output}"

local -r notes_dir="$(realpath "$(nt_dir)")"
local -r task_dir="$(nt_root_dir)"
local path fullpath display answer
for path in "${picked[@]}"; do
  fullpath="$(nt_note_path "${path}" "${task_dir}")" || return 1
  display="$(realpath --relative-to="${notes_dir}" "${fullpath}")" || return 1

  if [[ "${args["--yes"]}" != "1" ]]; then
    read -r -p "Close ${display}? [y/N] " answer || continue
    case "${answer}" in
    [yY] | [yY][eE][sS]) ;;
    *) continue ;;
    esac
  fi

  nt_task_set_status "${fullpath}" "CLOSED" || return 1
done
