#!/usr/bin/env bash
# Typeset a MusiXTeX file with the 3-pass route (TeX, musixflx, TeX).
# usage: tests/run.sh <pdftex|luatex|xetex> <file.tex> [outdir]
# Excerpts (\startextract) write no .mx1 and are done after the first pass.
set -euo pipefail
engine=$1
src=$(realpath "$2")
out=$(realpath -m "${3:-.}")
name=$(basename "${src%.tex}")
mkdir -p "$out"
cd "$out"
case $engine in
  pdftex) cmd=(pdftex) ;;
  luatex) cmd=(luatex --output-format=pdf) ;;
  xetex) cmd=(xetex) ;;
  *) echo "unknown engine: $engine" >&2; exit 2 ;;
esac
cmd+=(-interaction=nonstopmode -halt-on-error -jobname "$name")
export TEXINPUTS="$(dirname "$src"):${TEXINPUTS:-}"
rm -f "$name.mx1" "$name.mx2" "$name.pdf"
tex_pass() {
  if ! "${cmd[@]}" "$src" >/dev/null; then
    echo "$engine: $name failed, see $out/$name.log" >&2
    grep -A5 '^!' "$name.log" >&2 || true
    exit 1
  fi
}
tex_pass
if [[ -s $name.mx1 ]]; then
  musixflx "$name" >/dev/null
  tex_pass
fi
