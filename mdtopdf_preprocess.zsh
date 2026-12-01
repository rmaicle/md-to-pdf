typeset -a v_tex_files
typeset -a v_source_files
typeset -a v_source_fm_files
typeset -a v_source_bm_files

function preprocess_tex_images() {
    [[ ${flag_no_images} -eq 1 ]] && return
    [[ ! -d "${v_input_dir}/tex-images" ]] && mkdir -p "${v_input_dir}/tex-images"

    while IFS= read -r line || [[ -n "${line}" ]]; do
        typeset file="${line##[[:space:]]##}"
        file="${file%%[[:space:]]##}"

        [[ -z "${file}" || "${file}" == "x" || "${file}" =~ ^x[[:space:]]+ ]] && continue

        if [[ ! -f "${v_input_dir}/${file}" ]]; then
            echo_warn "Image TeX file not found, skipping: ${file}"
            continue
        fi

        v_tex_files+=("${v_input_dir}/${file}")
        cd "${v_input_dir}/${file:h}"

        typeset bname="${file:t:r}"
        echo "Rendering Vector Graphics Asset [${bname}.tex]..."

        pdflatex -interaction=nonstopmode -shell-escape "${file:t}" >/dev/null 2>&1

        for ext in aux log pdf png; do
            [[ -e "${bname}.${ext}" ]] && mv -f "${bname}.${ext}" "${v_input_dir}/tex-images/"
        done

        cd "${v_input_dir}"
    done < "${arg_image_file}"
}

function preprocess_markdown_contents() {
    v_source_files=()
    v_source_fm_files=()
    v_source_bm_files=()

    while IFS= read -r line || [[ -n "${line}" ]]; do
        typeset file="${line##[[:space:]]##}"
        file="${file%%[[:space:]]##}"

        [[ -z "${file}" || "${file}" == "x" || "${file}" =~ ^x[[:space:]]+ ]] && continue
        typeset bname="${file:t}"
        typeset absolute_filepath="${v_input_dir}/${file}"

        if [[ ! -f "${absolute_filepath}" ]]; then
            echo_error "Markdown source file not found: ${absolute_filepath}"
            exit 1
        fi

        if [[ "${bname}" =~ ^fm_[a-z]_ ]]; then
            [[ ${flag_no_frontmatter} -eq 0 ]] && v_source_fm_files+=("${absolute_filepath}")
        elif [[ "${bname}" =~ ^bm_[a-z]_ ]]; then
            [[ ${flag_no_backmatter} -eq 0 ]] && v_source_bm_files+=("${absolute_filepath}")
        else
            v_source_files+=("${absolute_filepath}")
        fi
    done < "${arg_markdown_file}"

    if [[ ${#v_source_files} -eq 0 && ${#v_source_fm_files} -eq 0 && ${#v_source_bm_files} -eq 0 ]]; then
        echo_error "No active markdown files found in ${arg_markdown_file}."
        exit 1
    fi
}
