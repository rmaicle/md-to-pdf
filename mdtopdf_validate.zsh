typeset v_input_dir="${DEFAULT_INPUT_DIR}"
typeset v_output_latex_file=""
typeset v_output_file=""

function verify_pandoc_version() {
    typeset v_pandoc_version="$(${PROGRAM} --version | head -n 1 | cut -d' ' -f2)"
    if [[ "${v_pandoc_version}" =~ ^3\.2\.[1-9] ]] || [[ "${v_pandoc_version}" =~ ^3\.[3-9] ]]; then
        echo "Note: Ensure \\pandocbounded macro is safely configured in your custom template layouts."
    fi
}

function validate_input_and_template_paths() {
    # 1. Resolve and Validate Markdown Content File
    if [[ "${arg_markdown_file:h}" != "." ]]; then
        if [[ ! -d "${arg_markdown_file:h}" ]]; then
            echo_error "Validation Failed: Markdown directory '${arg_markdown_file:h}' does not exist!"
            exit 1
        fi
        cd "${arg_markdown_file:h}"
        v_input_dir="$(pwd)"
        cd "${CURRENT_DIR}"
    else
        v_input_dir="${CURRENT_DIR}"
    fi

    if [[ ! -f "${v_input_dir}/${arg_markdown_file:t}" ]]; then
        echo_error "Validation Failed: Could not locate markdown list (${v_input_dir}/${arg_markdown_file:t})!"
        exit 1
    fi
    arg_markdown_file="${v_input_dir}/${arg_markdown_file:t}"

    # 2. Check Optional Image Content File
    if [[ ! -f "${v_input_dir}/${arg_image_file:t}" ]]; then
        flag_no_images=1
    else
        arg_image_file="${v_input_dir}/${arg_image_file:t}"
    fi

    # 3. Template Resolution
    if [[ "${arg_template_file:h}" == "." ]]; then
        if [[ -f "${v_input_dir}/${arg_template_file}" ]]; then
            arg_template_file="${v_input_dir}/${arg_template_file}"
        elif [[ -f "${DEFAULT_TEMPLATE_DIR}/${arg_template_file}" ]]; then
            arg_template_file="${DEFAULT_TEMPLATE_DIR}/${arg_template_file}"
        else
            echo_error "Validation Failed: Template '${arg_template_file}' could not be resolved."
            exit 1
        fi
    elif [[ ! -f "${arg_template_file}" ]]; then
        echo_error "Validation Failed: Template file '${arg_template_file}' not found."
        exit 1
    fi

    # 4. Dynamic Output Naming
    if [[ "${arg_output_file}" == "output" || -z "${arg_output_file}" ]]; then
        arg_output_file="${v_input_dir:t}"
    fi

    v_output_latex_file="${arg_output_file}.${DEFAULT_LATEX_EXT}"
    v_output_file="${arg_output_file}.${DEFAULT_OUTPUT_EXT}"
    arg_output_file="${arg_output_dir}/${v_output_file}"

    if [[ -f "${arg_output_dir}/${v_output_latex_file}" && ( ${flag_latex_output} -eq 1 || ${flag_latex_only_output} -eq 1 ) ]]; then
        echo_yellow "Warning: Overwriting existing LaTeX file: ${v_output_latex_file}"
    fi
    if [[ -f "${arg_output_file}" && ${flag_latex_only_output} -eq 0 ]]; then
        echo_yellow "Warning: Overwriting existing PDF file: ${v_output_file}"
    fi
}
