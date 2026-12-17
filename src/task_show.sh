## nt task show - show task notes under the @task book

local -a show_args=()
[[ "${args["--all"]}" == "1" ]] && show_args+=(--all)
[[ "${args["--enclose"]}" == "1" ]] && show_args+=(--enclose)
[[ "${args["--no-bat"]}" == "1" ]] && show_args+=(--no-bat)
[[ "${args["--no-preview"]}" == "1" ]] && show_args+=(--no-preview)
[[ "${args["--visual"]}" == "1" ]] && show_args+=(--visual)

local preview_metadata=0
[[ "${args["--preview-metadata"]}" == "1" ]] && preview_metadata=1
NT_PREVIEW_METADATA="${preview_metadata}" nt_task_command show "${show_args[@]}"
