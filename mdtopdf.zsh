#!/usr/bin/env zsh

# Usage:
#   - Run in current directory:
#     mdtopdf.zsh --latex-only
#   - Pass full or partial document directory name (before or after flags):
#     mdtopdf.zsh dev-guide
#     mdtopdf.zsh --latex-only dev-g
#   - Pass relative/absolute path:
#     mdtopdf.zsh ~/Documents/book_project --draft

# Strict Environment Setup
set -e
set -u
set -o pipefail
setopt extended_glob

typeset -F SECONDS=0

typeset -r HOME_DIR="${HOME}"
typeset -r SCRIPT_NAME="${0:t}"
typeset -r SCRIPT_DIR="${0:A:h}"

typeset CURRENT_DIR="$(pwd)"

# Securely source environment utilities if they exist
for utils in dirstack echo debug; do
    if [[ -f "${SCRIPT_DIR}/${utils}.zsh" ]]; then
        source "${SCRIPT_DIR}/${utils}.zsh"
    elif [[ -f "/usr/local/bin/${utils}.zsh" ]]; then
        source "/usr/local/bin/${utils}.zsh"
    else
        echo "Warning: Missing ${utils}.zsh"
    fi
done

# Initialize Script Global Variable Options
typeset -r PROGRAM_DEFAULT="pandoc"
typeset -r PROGRAM_ALT="pandoc-latest"
typeset PROGRAM="${PROGRAM_DEFAULT}"
typeset -r PANDA_LUA="/usr/local/bin/panda.lua"
typeset -r HEADER="Convert markdown files to PDF using Pandoc.\nCopyright (C) 2019-2022 Ricardo Maicle"

# Source module scripts
source "${SCRIPT_DIR}/mdtopdf_parse_args.zsh"
source "${SCRIPT_DIR}/mdtopdf_validate.zsh"
source "${SCRIPT_DIR}/mdtopdf_preprocess.zsh"
source "${SCRIPT_DIR}/mdtopdf_compile.zsh"

function find_project_root() {
    typeset dir="${1}"
    while [[ "${dir}" != "/" ]]; do
        if [[ -f "${dir}/project.root" ]]; then
            echo "${dir}"
            return 0
        fi
        dir="${dir:h}"
    done
    return 1
}

function resolve_target_directory() {
    typeset target_input="${1:-}"
    typeset resolved_dir=""

    if [[ -z "${target_input}" ]]; then
        resolved_dir="${CURRENT_DIR}"
    elif [[ -d "${target_input}" ]]; then
        resolved_dir="${target_input}"
    elif [[ -d "./${target_input}" ]]; then
        resolved_dir="./${target_input}"
    else
        # Partial directory name match in current workspace (e.g., "dev-g" -> "dev-guide")
        typeset -a matches=( ./${target_input}*(/N) )
        if [[ ${#matches} -eq 1 ]]; then
            resolved_dir="${matches[1]}"
            echo "Matched partial document ID '${target_input}' -> '${resolved_dir:t}'"
        elif [[ ${#matches} -gt 1 ]]; then
            echo_error "Ambiguous document ID '${target_input}'. Matches: ${matches[*]//:t}\nAborting."
            exit 1
        else
            echo_error "Document directory '${target_input}' not found.\nAborting."
            exit 1
        fi
    fi

    cd "${resolved_dir}"
    CURRENT_DIR="$(pwd)"
    v_input_dir="${CURRENT_DIR}"
    arg_output_file="${CURRENT_DIR:t}"
}

function main() {
    if ! command -v "${PROGRAM}" &> /dev/null ; then
        echo_error "Pandoc not found.\nDownload program from pandoc.org"
        exit 1
    fi

    # Parse CLI options first (captures positional doc-id regardless of flag order)
    parse_cli_arguments "$@"

    # Resolve target document directory (supports full path, exact name, or partial prefix)
    resolve_target_directory "${target_doc_arg:-}"

    # Auto-detect project root via 'project.root' sentinel file if --od was not specified
    if [[ ${flag_custom_od} -eq 0 ]]; then
        typeset detected_root=""
        if detected_root="$(find_project_root "${CURRENT_DIR}")"; then
            arg_output_dir="${detected_root}/build/doc"
            mkdir -p "${arg_output_dir}"
        else
            arg_output_dir="${CURRENT_DIR}"
        fi
    fi

    verify_pandoc_version
    validate_input_and_template_paths
    preprocess_tex_images
    preprocess_markdown_contents
    run_pandoc_compilation
    cleanup_temp_files

    typeset -F elapsed=${SECONDS}
    typeset -i mins=$(( ${elapsed%.*} / 60 ))
    typeset -F secs=$(( elapsed - (mins * 60) ))

    if (( mins > 0 )); then
        printf "Total build time: %dm %.2fs\n" "${mins}" "${secs}"
    else
        printf "Total build time: %.2f seconds\n" "${secs}"
    fi
}

main "$@"
