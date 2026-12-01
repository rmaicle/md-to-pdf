# Core Configuration Matrix
typeset -r DEFAULT_MARKDOWN_CONTENT_FILE="markdownlist.txt"
typeset -r DEFAULT_IMAGE_CONTENT_FILE="imagelist.txt"

typeset -r DEFAULT_PDF_ENGINE="pdflatex"
typeset -r ALTERNATIVE_PDF_ENGINE="xelatex"
typeset -a -r PDF_ENGINES=("${DEFAULT_PDF_ENGINE}" "${ALTERNATIVE_PDF_ENGINE}")

typeset -r PAPER_A4="a4"
typeset -r PAPER_A5="a5"
typeset -r PAPER_B5="b5"
typeset -r PAPER_LETTER="letter"
typeset -r DEFAULT_PAPER_SIZE="${PAPER_A4}"
typeset -a -r PAPER_SIZES=("${PAPER_A4}" "${PAPER_A5}" "${PAPER_B5}" "${PAPER_LETTER}")

typeset -r DEFAULT_FONT_SIZE="10"
typeset -a -r FONT_SIZES=("6" "7" "8" "9" "${DEFAULT_FONT_SIZE}" "11" "12")

typeset -r DEFAULT_TEMPLATE_DIR="/usr/local/share"
typeset -r DEFAULT_TEMPLATE_FILE="template_doc.tex"
typeset -r DEFAULT_INPUT_DIR="${CURRENT_DIR}"
typeset -r DEFAULT_OUTPUT_DIR="${CURRENT_DIR}"
typeset -r DEFAULT_OUTPUT_FILE="output"
typeset -r DEFAULT_OUTPUT_EXT="pdf"
typeset -r DEFAULT_LATEX_EXT="tex"
typeset -r DEFAULT_TOC_DEPTH="2"

typeset -r DEFAULT_SKIP_FILE_MARKER_ONLY="x"
typeset -r DEFAULT_SKIP_FILE_MARKER="${DEFAULT_SKIP_FILE_MARKER_ONLY} "
typeset -r DEFAULT_PREPROCESSOR_FILE_MARKER="pp-"

# Dynamic Arguments State
typeset target_doc_arg=""
typeset arg_paper_size="${DEFAULT_PAPER_SIZE}"
typeset arg_font_size="${DEFAULT_FONT_SIZE}"
typeset arg_markdown_file="${DEFAULT_MARKDOWN_CONTENT_FILE}"
typeset arg_image_file="${DEFAULT_IMAGE_CONTENT_FILE}"
typeset arg_template_file="${DEFAULT_TEMPLATE_FILE}"
typeset arg_pdf_engine="${DEFAULT_PDF_ENGINE}"
typeset arg_toc_depth="${DEFAULT_TOC_DEPTH}"
typeset arg_output_dir="${DEFAULT_OUTPUT_DIR}"
typeset arg_output_file="${DEFAULT_OUTPUT_FILE}"

# Flags
typeset flag_custom_od=0
typeset flag_draft=3
typeset flag_show_frame=0
typeset flag_latex_output=0
typeset flag_latex_only_output=0
typeset flag_no_images=0
typeset flag_no_backmatter=0
typeset flag_no_frontmatter=0
typeset flag_no_copyright=0
typeset flag_no_toc=0
typeset flag_no_lof=0
typeset flag_no_lot=0
typeset flag_debug_mode=0

function show_usage() {
cat << EOF
${HEADER}

Usage:
  ${SCRIPT_NAME} [doc-id | target_dir] [options...]

Options:
  -h, --help              Print this help message and exit
      --debug             Enable debug mode (retain temporary files)
      --draft             Compile as draft version
      --ms                Compile as manuscript version
      --engine <engine>   PDF engine (${(j:, :)PDF_ENGINES}); default: ${DEFAULT_PDF_ENGINE}
      --font-size <pt>    Base font size (${(j:, :)FONT_SIZES}); default: ${DEFAULT_FONT_SIZE}
      --image <file>      Image list file; default: ${DEFAULT_IMAGE_CONTENT_FILE}
      --markdown <file>   Markdown list file; default: ${DEFAULT_MARKDOWN_CONTENT_FILE}
      --latex             Output intermediate .tex file alongside PDF
      --latex-only        Output .tex file only and skip PDF generation
      --no-backmatter     Exclude backmatter files
      --no-copyright      Exclude copyright block
      --no-frontmatter    Exclude frontmatter files
      --no-image[s]       Skip LaTeX image generation
      --no-lof            Exclude List of Figures
      --no-lot            Exclude List of Tables
      --no-toc            Exclude Table of Contents
      --od <dir>          Output directory; default: <project.root>/build/doc or current dir
      --of <name>         Output filename (without extension)
      --paper[-size] <s>  Paper size (${(j:, :)PAPER_SIZES}); default: ${DEFAULT_PAPER_SIZE}
      --show-frame        Render page layout margin frames
      --template <file>   LaTeX template file; default: ${DEFAULT_TEMPLATE_FILE}
      --toc-depth <num>   Table of contents depth; default: ${DEFAULT_TOC_DEPTH}
      --use-latest        Use '${PROGRAM_ALT}' if available
EOF
}

function parse_cli_arguments() {
    typeset -A opts
    zparseopts -D -F -A opts -- \
        h -help \
        -debug \
        -draft \
        -ms \
        -engine: \
        -font-size: \
        -image: \
        -markdown: \
        -latex-only \
        -latex \
        -no-backmatter \
        -no-copyright \
        -no-frontmatter \
        -no-images \
        -no-image \
        -no-lof \
        -no-lot \
        -no-toc \
        -od: \
        -of: \
        -paper-size: \
        -paper: \
        -show-frame \
        -template: \
        -toc-depth: \
        -use-latest || { echo_error "Aborting due to invalid CLI options." ; exit 1 }

    # Strip "--" separator if present
    [[ "${1:-}" == "--" ]] && shift

    # Capture at most 1 positional argument (doc-id or target directory)
    if [[ $# -eq 1 ]]; then
        target_doc_arg="${1}"
    elif [[ $# -gt 1 ]]; then
        echo_error "Unrecognized argument(s): $*\nAborting."
        exit 1
    fi

    if (( ${+opts[-h]} || ${+opts[-help]} )); then
        show_usage
        exit 0
    fi

    # Boolean Flags
    (( ${+opts[--debug]} ))          && flag_debug_mode=1
    (( ${+opts[--draft]} ))          && flag_draft=1
    (( ${+opts[--ms]} ))             && flag_draft=2
    (( ${+opts[--latex]} ))          && flag_latex_output=1
    (( ${+opts[--latex-only]} ))     && flag_latex_only_output=1
    (( ${+opts[--no-backmatter]} ))  && flag_no_backmatter=1
    (( ${+opts[--no-copyright]} ))   && flag_no_copyright=1
    (( ${+opts[--no-frontmatter]} )) && flag_no_frontmatter=1
    (( ${+opts[--no-lof]} ))         && flag_no_lof=1
    (( ${+opts[--no-lot]} ))         && flag_no_lot=1
    (( ${+opts[--no-toc]} ))         && flag_no_toc=1
    (( ${+opts[--show-frame]} ))     && flag_show_frame=1

    if (( ${+opts[--no-image]} || ${+opts[--no-images]} )); then
        flag_no_images=1
    fi

    if (( ${+opts[--use-latest]} )); then
        if command -v "${PROGRAM_ALT}" &> /dev/null; then
            PROGRAM="${PROGRAM_ALT}"
        fi
    fi

    # Value Arguments
    if (( ${+opts[--engine]} )); then
        arg_pdf_engine="${opts[--engine]:l}"
        if [[ -z ${(M)PDF_ENGINES:#$arg_pdf_engine} ]]; then
            echo_error "Unrecognized PDF engine: ${arg_pdf_engine}\nAborting."
            exit 1
        fi
    fi

    if (( ${+opts[--font-size]} )); then
        arg_font_size="${opts[--font-size]}"
        if [[ -z ${(M)FONT_SIZES:#$arg_font_size} ]]; then
            echo_error "Unrecognized font size: ${arg_font_size}\nAborting."
            exit 1
        fi
    fi

    if (( ${+opts[--image]} )); then
        arg_image_file="${opts[--image]}"
    fi

    if (( ${+opts[--markdown]} )); then
        arg_markdown_file="${opts[--markdown]}"
    fi

    if (( ${+opts[--od]} )); then
        flag_custom_od=1
        arg_output_dir="${opts[--od]}"
        [[ ! -d "${arg_output_dir}" ]] && mkdir -p "${arg_output_dir}"
        cd "${arg_output_dir}" && arg_output_dir="$(pwd)" && cd "${CURRENT_DIR}"
    fi

    if (( ${+opts[--of]} )); then
        arg_output_file="${opts[--of]}"
    fi

    if (( ${+opts[--paper]} || ${+opts[--paper-size]} )); then
        arg_paper_size="${opts[--paper]:-${opts[--paper-size]}}"
        arg_paper_size="${arg_paper_size:l}"
        [[ "${arg_paper_size}" == "usletter" ]] && arg_paper_size="letter"
        if [[ -z ${(M)PAPER_SIZES:#$arg_paper_size} ]]; then
            echo_error "Unrecognized paper size: ${arg_paper_size}\nAborting."
            exit 1
        fi
    fi

    if (( ${+opts[--template]} )); then
        arg_template_file="${opts[--template]}"
    fi

    if (( ${+opts[--toc-depth]} )); then
        arg_toc_depth="${opts[--toc-depth]}"
    fi
}
