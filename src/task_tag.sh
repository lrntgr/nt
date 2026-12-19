## nt task tag - add or remove tags on task notes under the @task book

# Parse leading tag operations (+tag to add, -tag to remove), then optional filter expression
local -a tokens=("${other_args[@]}")
local -a operations=()
while [[ "${#tokens[@]}" -gt 0 && "${tokens[0]}" =~ ^[+-] ]]; do
  operations+=("${tokens[0]}")
  tokens=("${tokens[@]:1}")
done

if [[ "${#operations[@]}" -eq 0 ]]; then
  printf 'nt: no tag operation given\n' >&2
  return 1
fi

local operation
for operation in "${operations[@]}"; do
  if [[ "${#operation}" -le 1 ]]; then
    printf 'nt: invalid tag operation: %s\n' "${operation}" >&2
    return 1
  fi
done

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
local path fullpath display metadata status priority current_tags new_tags
local tag existing
for path in "${picked[@]}"; do
  fullpath="$(nt_note_path "${path}" "${task_dir}")" || return 1
  display="$(realpath --relative-to="${task_dir}" "${fullpath}")" || return 1
  metadata="$(nt_task_metadata "${fullpath}")" || return 1
  IFS=$'\t' read -r status priority current_tags <<<"${metadata}"

  local -a tags=()
  if [[ -n "${current_tags}" ]]; then
    IFS=',' read -r -a tags <<<"${current_tags}"
  fi

  for operation in "${operations[@]}"; do
    tag="${operation:1}"
    if [[ "${operation:0:1}" == "+" ]]; then
      local found=0
      for existing in "${tags[@]}"; do
        if [[ "${existing}" == "${tag}" ]]; then
          found=1
          break
        fi
      done
      [[ "${found}" -eq 0 ]] && tags+=("${tag}")
    else
      local -a kept=()
      for existing in "${tags[@]}"; do
        [[ "${existing}" == "${tag}" ]] || kept+=("${existing}")
      done
      tags=("${kept[@]}")
    fi
  done

  new_tags=""
  if [[ "${#tags[@]}" -gt 0 ]]; then
    local IFS=','
    new_tags="${tags[*]}"
  fi

  if [[ "${new_tags}" != "${current_tags}" ]]; then
    nt_task_set_field "${fullpath}" "tags" "${new_tags}" || return 1
  fi

  if [[ -n "${new_tags}" ]]; then
    printf '%s: tags %s\n' "${display}" "${new_tags}"
  else
    printf '%s: tags\n' "${display}"
  fi
done
