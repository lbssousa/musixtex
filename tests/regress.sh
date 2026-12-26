#!/usr/bin/env bash
# Regression: musixlyr in syllable mode, with lines of variable height
# (\musixlyrfixedlines{false}), must typeset exactly like the original
# musixlyr 2.1c installed with TeX Live.
# usage: tests/regress.sh <engine> <file.tex> [outdir]
#   engine: pdflatex | pdftex | luatex | xetex ...; plain files go through
#   tests/run.sh, LaTeX files through the engine directly (one pass each).
set -euo pipefail
engine=$1
src=$(realpath "$2")
out=$(realpath -m "${3:-/tmp/musixlyr-regress}")
name=$(basename "${src%.tex}")
here=$(dirname "$(realpath "$0")")
fork=$(dirname "$here")/tex
mkdir -p "$out/orig" "$out/fork"

typeset_one() { # dir texinputs preamble
  local dir=$1 texinputs=$2 pre=$3
  (
    cd "$dir"
    export TEXINPUTS="$texinputs$(dirname "$src"):"
    export LUAINPUTS="$TEXINPUTS"
    rm -f "$name".{pdf,mx1,mx2,aux}
    case $engine in
      *latex)
        for _ in 1 2 3; do
          $engine -interaction=nonstopmode -halt-on-error -jobname "$name" "$pre\\input{$src}" >/dev/null \
            || { echo "$engine failed in $dir" >&2; grep -A5 '^!' "$name.log" >&2; exit 1; }
        done ;;
      *)
        printf '%s\\input %s\n' "$pre" "$src" > "$name-wrap.tex"
        "$here/run.sh" "$engine" "$name-wrap.tex" . >/dev/null
        mv "$name-wrap.pdf" "$name.pdf" ;;
    esac
  )
}

# the original: the system tree only; the fork: its tex/ first, in 2.1c mode
typeset_one "$out/orig" "" ""
typeset_one "$out/fork" "$fork//:" '\def\musixlyrcentering{syllable}\def\musixlyrfixedlines{false}'

pdftoppm -r 100 -png "$out/orig/$name.pdf" "$out/orig/$name"
pdftoppm -r 100 -png "$out/fork/$name.pdf" "$out/fork/$name"
status=0
n_orig=$(ls "$out/orig/$name"-*.png | wc -l)
n_fork=$(ls "$out/fork/$name"-*.png | wc -l)
if [[ $n_orig != "$n_fork" ]]; then
  echo "$name: $n_orig pages originally, $n_fork with the fork"; exit 1
fi
for png in "$out/orig/$name"-*.png; do
  page=$(basename "$png")
  diff=$(compare -metric AE "$png" "$out/fork/$page" null: 2>&1 || true)
  diff=${diff%% *}
  if [[ $diff != 0 ]]; then
    echo "$name $page: $diff pixels differ"
    status=1
  fi
done
[[ $status == 0 ]] && echo "$name ($engine): identical, $n_orig pages"
exit $status
