## nt task list - list task notes under the @task book

# Fetch the filtered task paths
local output
output="$(nt_task_command list)" || return 1
[[ -z "${output}" ]] && return 0

local -a paths
mapfile -t paths <<<"${output}"

local -r dir="$(realpath "$(nt_dir)")/task"
local -a rows=()
local path fullpath metadata status priority tags rank
for path in "${paths[@]}"; do
  fullpath="$(nt_note_path "${path}" "${dir}")" || return 1
  metadata="$(nt_task_metadata "${fullpath}")" || return 1
  IFS=$'\t' read -r status priority tags <<<"${metadata}"

  # Filter CLOSED tasks unless requested, or keep only CLOSED ones
  if [[ "${args["--replay"]}" != "1" ]]; then
    if [[ "${args["--only-closed"]}" == "1" ]]; then
      [[ "${status}" == "CLOSED" ]] || continue
    elif [[ "${status}" == "CLOSED" && "${args["--closed"]}" != "1" ]]; then
      continue
    fi
  fi

  case "${status}" in
  OPENED) rank=0 ;;
  CLOSED) rank=1 ;;
  *) rank=2 ;;
  esac
  rows+=("${rank}"$'\t'"${priority}"$'\t'"${status}"$'\t'"${path}"$'\t'"${tags}")
done
[[ "${#rows[@]}" -eq 0 ]] && return 0

# Order by status, then priority descending, then filename
local -a sorted=()
if [[ "${args["--replay"]}" == "1" ]]; then
  sorted=("${rows[@]}")
else
  local sorted_output
  sorted_output="$(printf '%s\n' "${rows[@]}" | sort -t $'\t' -k1,1n -k2,2nr -k4,4V)" || return 1
  mapfile -t sorted <<<"${sorted_output}"
fi

local row max_path=4
if [[ "${args["--no-table"]}" != "1" ]]; then
  for row in "${sorted[@]}"; do
    IFS=$'\t' read -r rank priority status path tags <<<"${row}"
    [[ "${#path}" -gt "${max_path}" ]] && max_path="${#path}"
  done
  printf '%-*s %-10s %-8s %s\n' "${max_path}" "TASK" "STATUS" "PRIORITY" "TAGS"
fi

for row in "${sorted[@]}"; do
  IFS=$'\t' read -r rank priority status path tags <<<"${row}"
  if [[ "${args["--no-table"]}" == "1" ]]; then
    printf '%s\n' "${path}"
  else
    printf '%-*s %-10s %-8s %s\n' "${max_path}" "${path}" "${status}" "${priority}" "${tags}"
  fi
done
