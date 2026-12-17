## nt task move - move or rename task notes under the @task book

local -a move_args=()
[[ "${args["--all"]}" == "1" ]] && move_args+=(--all)
[[ "${args["--no-preview"]}" == "1" ]] && move_args+=(--no-preview)
[[ "${args["--raw"]}" == "1" ]] && move_args+=(--raw)
[[ -n "${args["--to"]:-}" ]] && move_args+=(--to "${args["--to"]}")

local preview_metadata=0
[[ "${args["--preview-metadata"]}" == "1" ]] && preview_metadata=1
NT_PREVIEW_METADATA="${preview_metadata}" nt_task_command move "${move_args[@]}"
