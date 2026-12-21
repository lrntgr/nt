## nt info - show notes directory and counts

# Resolve the notes directory
local dir
dir="$(realpath "$(nt_dir)")"
if [[ ! -d "${dir}" ]]; then
  printf 'nt: notes directory not found: %s\n' "${dir}" >&2
  return 1
fi

# Count all note files, including hidden ones and tasks
local -a files=()
mapfile -t files < <(nt_list_files "${deps["file_finder"]}" "${dir}")

# Count task files under the @task book, including opened and closed ones
local -a task_files=()
if [[ -d "${dir}/task" ]]; then
  mapfile -t task_files < <(nt_list_files "${deps["file_finder"]}" "${dir}/task")
fi

printf 'NT_DIR: %s\n' "${dir}"
printf 'Notes: %s\n' "${#files[@]}"
printf 'Tasks: %s\n' "${#task_files[@]}"
