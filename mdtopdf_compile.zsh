typeset -a v_pp_fm_files
typeset -a v_pp_bm_files
typeset v_include_front_matter=""
typeset v_include_back_matter=""

typeset md_ext="-f markdown+alerts -f markdown+blank_before_blockquote -f markdown+blank_before_header \
-f markdown+escaped_line_breaks -f markdown+fancy_lists -f markdown+fenced_code_blocks -f markdown+footnotes \
-f markdown+grid_tables -f markdown+header_attributes -f markdown+implicit_figures -f markdown+inline_code_attributes \
-f markdown+multiline_tables -f markdown+line_blocks -f markdown+link_attributes -f markdown+pipe_tables \
-f markdown+raw_attribute -f markdown+raw_tex -f markdown+space_in_atx_header -f markdown+table_captions"

function run_pandoc_compilation() {
    cd "${v_input_dir}"

    typeset -a p_opts=(
        "--top-level-division=chapter"
        "--number-sections"
        "--metadata=fontsize:${arg_font_size}"
        "--toc-depth=${arg_toc_depth}"
        "--syntax-highlighting=idiomatic"
    )
    [[ -f "${PANDA_LUA}" ]] && p_opts+=("--lua-filter=${PANDA_LUA}")
    [[ -n "${arg_paper_size}" ]] && p_opts+=("--metadata=papersize:${arg_paper_size}")
    [[ ${flag_draft} -eq 1 ]] && p_opts+=("--metadata=is_draft=true")
    [[ ${flag_draft} -eq 2 ]] && p_opts+=("--metadata=is_ms=true")
    [[ ${flag_show_frame} -eq 1 ]] && p_opts+=("--metadata=show_frame=true")
    [[ ${flag_no_copyright} -eq 0 ]] && p_opts+=("--metadata=with_copyright:true")
    [[ ${flag_no_toc} -eq 0 ]] && p_opts+=("--table-of-contents")
    [[ ${flag_no_lof} -eq 0 ]] && p_opts+=("--metadata=with_lof:true")
    [[ ${flag_no_lot} -eq 0 ]] && p_opts+=("--metadata=with_lot:true")

    # Render Frontmatter
    if [[ ${#v_source_fm_files} -gt 0 ]]; then
        for f in "${v_source_fm_files[@]}"; do
            typeset texf="${f:r}.${DEFAULT_LATEX_EXT}"
            v_pp_fm_files+=("${texf}")
            v_include_front_matter+="--include-before-body=${texf} "
            ${=PROGRAM} "${f}" "${p_opts[@]}" ${=md_ext} --to=latex > "${texf}"
        done
    fi

    # Render Backmatter
    if [[ ${#v_source_bm_files} -gt 0 ]]; then
        for f in "${v_source_bm_files[@]}"; do
            typeset texf="${f:r}.${DEFAULT_LATEX_EXT}"
            v_pp_bm_files+=("${texf}")
            v_include_back_matter+="--include-after-body=${texf} "
            ${=PROGRAM} "${f}" "${p_opts[@]}" ${=md_ext} --to=latex > "${texf}"
        done
    fi

    typeset -a optional_build_args=()
    [[ -n "${v_include_front_matter}" ]] && optional_build_args+=(${=v_include_front_matter})
    [[ -n "${v_include_back_matter}" ]]  && optional_build_args+=(${=v_include_back_matter})

    # Intermediate LaTeX Pass
    if [[ ${flag_latex_output} -eq 1 || ${flag_latex_only_output} -eq 1 ]]; then
        echo "Compiling LaTeX Intermediate Output Step..."
        ${=PROGRAM} "${v_source_files[@]}" "${optional_build_args[@]}" \
            --resource-path="${v_input_dir}:${v_input_dir}/tex-images" \
            --template="${arg_template_file}" "${p_opts[@]}" ${=md_ext} \
            --standalone --to=latex > "${v_output_latex_file}"

        if [[ "$(pwd)" != "${arg_output_dir}" ]]; then
            mv -f "${v_output_latex_file}" "${arg_output_dir}/${v_output_latex_file}"
        fi
    fi

    # Final PDF Pass
    if [[ ${flag_latex_only_output} -eq 0 ]]; then
        echo "Compiling Markdown sources into target PDF Document Asset..."
        ${=PROGRAM} "${v_source_files[@]}" \
            "${optional_build_args[@]}" \
            --pdf-engine="${arg_pdf_engine}" \
            --resource-path="${v_input_dir}:${v_input_dir}/tex-images" \
            --template="${arg_template_file}" "${p_opts[@]}" ${=md_ext} \
            --standalone --output="${v_output_file}"

        if [[ "$(pwd)" != "${arg_output_dir}" ]]; then
            mv -f "${v_output_file}" "${arg_output_file}"
        fi
    fi
}

function cleanup_temp_files() {
    typeset v_base_filename="${v_output_file:r}"

    rm -f "${v_base_filename}".(aux|lof|log|lot|toc)(N)

    if [[ ${flag_debug_mode} -eq 0 ]]; then
        [[ ${#v_pp_fm_files} -gt 0 ]] && rm -f "${v_pp_fm_files[@]}"
        [[ ${#v_pp_bm_files} -gt 0 ]] && rm -f "${v_pp_bm_files[@]}"
        [[ -d "tex-images" ]] && rm -rf "tex-images"
    fi

    echo "Clean conversion pipeline complete. Enjoy your document!"
}
