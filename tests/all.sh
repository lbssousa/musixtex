#!/usr/bin/env bash
# Every test; run inside `nix develop` (or with TeX Live, poppler and
# ImageMagick on PATH and TEXINPUTS/LUAINPUTS pointing at ./tex// first).
#   tests/all.sh           run the tests
#   tests/all.sh --update  rewrite the reference images in tests/vowel/ref
set -uo pipefail
cd "$(dirname "$(realpath "$0")")/.."
out=${TEST_OUT:-$(mktemp -d)}
update=${1:-}
fail=0
step() { printf '\n== %s\n' "$*"; }
check() { "$@" || { echo "FAILED: $*"; fail=1; }; }

step "Lua vowel rules"
check texlua tests/vowels_test.lua

step "TeX syllable splitting"
for e in pdftex xetex luatex; do
  mkdir -p "$out/split-$e"
  (cd "$out/split-$e" && case $e in luatex) luatex --output-format=pdf -interaction=nonstopmode "$OLDPWD/tests/split-test.tex" ;; *) $e -interaction=nonstopmode "$OLDPWD/tests/split-test.tex" ;; esac) >/dev/null 2>&1
  line=$(grep -h 'split-test:' "$out/split-$e/split-test.log" || echo "split-test: did not run")
  echo "$e: $line"
  grep -h '^FAIL' "$out/split-$e/split-test.log" || true
  [[ $line == "split-test: 0 failures"* ]] || fail=1
done

step "Lyric ties"
for e in pdftex xetex luatex; do
  mkdir -p "$out/tie-$e"
  (cd "$out/tie-$e" && case $e in luatex) luatex --output-format=pdf -interaction=nonstopmode "$OLDPWD/tests/tie/tie-test.tex" ;; *) $e -interaction=nonstopmode "$OLDPWD/tests/tie/tie-test.tex" ;; esac) >/dev/null 2>&1
  line=$(grep -h 'tie-test:' "$out/tie-$e/tie-test.log" || echo "tie-test: did not run")
  echo "$e: $line"
  grep -h '^FAIL' "$out/tie-$e/tie-test.log" || true
  [[ $line == "tie-test: 0 failures"* ]] || fail=1
done

step "Text centred on bar lines (\\bartext)"
for e in pdftex xetex luatex; do
  if tests/run.sh $e tests/bartext/bartext-test.tex "$out/bartext-$e" >/dev/null 2>&1; then
    printf '%s: ' $e
    python3 -I tests/bartext/check-bartext.py "$out/bartext-$e/bartext-test.log" || fail=1
  else
    echo "$e: bartext-test did not run"; fail=1
  fi
done

step "Regression: syllable mode is musixlyr 2.1c"
for e in pdftex luatex xetex; do
  check tests/regress.sh $e doc/musixlyr/examples/nonmoriar.tex "$out/reg-nonmoriar-$e"
  check tests/regress.sh $e tests/vowel/piece.tex "$out/reg-piece-$e"
done
check tests/regress.sh pdflatex doc/musixlyr/mxlyrdoc.tex "$out/reg-mxlyrdoc"

step "Stanza baselines: every verse keeps one baseline"
check_lines() { # pdf, expectation (pass|fail)
  local res
  res=$(python3 -I tests/stanzas/check-baselines.py "$1" | tail -1)
  if [[ $2 == pass ]]; then
    [[ $res == *" 0 misaligned" ]] || { echo "$1: $res"; fail=1; return; }
  else
    [[ $res != *" 0 misaligned" ]] || { echo "$1: no misalignment with \\musixlyrfixedlines{false}"; fail=1; return; }
  fi
  echo "$(basename "$1"): $res (expected: $2)"
}
for e in pdftex luatex xetex; do
  check tests/run.sh $e tests/stanzas/layout-plain.tex "$out/stanzas-$e" && check_lines "$out/stanzas-$e/layout-plain.pdf" pass
done
mkdir -p "$out/stanzas-latex"
(cd "$out/stanzas-latex" &&
  pdflatex -interaction=nonstopmode -halt-on-error "$OLDPWD/tests/stanzas/psalm-ebgaramond.tex" >/dev/null &&
  pdflatex -interaction=nonstopmode -halt-on-error -jobname psalm-old \
    "\\def\\musixlyrfixedlines{false}\\input{$OLDPWD/tests/stanzas/psalm-ebgaramond.tex}" >/dev/null) \
  || { echo "psalm-ebgaramond failed"; fail=1; }
check_lines "$out/stanzas-latex/psalm-ebgaramond.pdf" pass
# the bug itself, to be sure the test can see it
check_lines "$out/stanzas-latex/psalm-old.pdf" fail

step "Vowel mode against the reference images"
mkdir -p tests/vowel/ref
for spec in pdftex:vowel-demo pdftex:piece luatex:unicode-demo xetex:unicode-demo; do
  e=${spec%%:*} doc=${spec#*:}
  check tests/run.sh $e tests/vowel/$doc.tex "$out/vowel-$e"
  png="$out/vowel-$e/$doc-$e"
  pdftoppm -r 100 -png -singlefile "$out/vowel-$e/$doc.pdf" "$png"
  ref=tests/vowel/ref/$doc-$e.png
  if [[ $update == --update ]]; then
    cp "$png.png" "$ref"; echo "updated $ref"
  else
    diff=$(compare -metric AE "$ref" "$png.png" null: 2>&1 || true)
    diff=${diff%% *}
    if [[ $diff == 0 ]]; then echo "$doc ($e): matches"
    else echo "$doc ($e): $diff pixels differ from $ref (see $png.png)"; fail=1; fi
  fi
done

echo
if [[ $fail == 0 ]]; then echo "all tests passed"; else echo "some tests FAILED (output in $out)"; fi
exit $fail
