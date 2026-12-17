## nt task edit - edit task notes under the @task book

export NT_TASK_SELECT=1
[[ "${args["--closed"]}" == "1" ]] && export NT_TASK_CLOSED=1
[[ "${args["--only-closed"]}" == "1" ]] && export NT_TASK_ONLY_CLOSED=1
[[ "${args["--no-table"]}" == "1" ]] && export NT_TASK_NO_TABLE=1

local -a edit_args=()
[[ "${args["--all"]}" == "1" ]] && edit_args+=(--all)
[[ "${args["--batch"]}" == "1" ]] && edit_args+=(--batch)
[[ "${args["--no-preview"]}" == "1" ]] && edit_args+=(--no-preview)

local preview_metadata=0
[[ "${args["--preview-metadata"]}" == "1" ]] && preview_metadata=1
NT_PREVIEW_METADATA="${preview_metadata}" nt_task_command edit "${edit_args[@]}"
