# MusiXTeX with vowel centering of lyrics

A fork of [MusiXTeX](https://ctan.org/pkg/musixtex) 1.41 in which
**musixlyr** anchors every syllable on its vowel group, as
[gregoriotex](https://gregorio-project.github.io/) does: the vowel, the
diphthong, or a group of letters you mark is centred on the first note of
the syllable, and the consonants hang out on both sides. Upstream musixlyr
centres the whole syllable, and puts a syllable that starts a melisma flush
left.

```tex
\input musixtex
\input musixlyr
\lyrlanguage{pt}                     % latin (default), pt, en, ...
\setlyrics{v}{Gló-ria a Deus, s[tr]a-ve}   % [ ] marks the centre by hand
\assignlyrics1{v}
```

- Without marks, the vowel group is found with Gregorio's rules: the first
  run of vowels, minus a prefix (Latin *i*/*u* before a vowel, *qu*), plus
  a suffix (English *w*). LuaTeX reads `tex/musixlyr-vowels.dat`, in
  Gregorio's `gregorio-vowels.dat` format, through
  `tex/musixlyr-vowels.lua`. pdfTeX and XeTeX use the TeX rules in
  `tex/musixlyr-vowels.tex`, including UTF-8 accented letters in pdfTeX.
- A syllable with control sequences, braces or spaces is centred as a
  whole unless it has marks: write `l[\'e]`.
- `\lyrcentering{syllable}` with `\lyrfixedlinesfalse` (or
  `\def\musixlyrcentering{syllable}\def\musixlyrfixedlines{false}` before
  `\input musixlyr`) gives musixlyr 2.1c's output exactly (except that `[` and `]` are
  markup and not printed; write `{[}` for a literal bracket).

- A tilde joins two syllables sung on one note (elisions), as in
  gregoriotex: `Gló-ria~ao` prints a small tie (‿) between *ria* and *ao*.
  For vowel centering the tie is a consonant, so the centre is *ia*.
  `\setlyrictie{undertie|overtie|doubletie|space}` chooses the tie, as
  gregoriotex's `\gresetlyrictie`; `space` gives back TeX's unbreakable
  space of musixlyr 2.1c, and `\lyrtie` can be redefined.

The manual is
[`doc/musixlyr/mxlyrcenter.pdf`](doc/musixlyr/mxlyrcenter.pdf), with the
commands `\lyrcentering`, `\lyrlanguage`, `\setlyrcenterdelims`,
`\lyrvowelrules`, `\lyrvowelalias` and `\setlyrictie`.

## Text on bar lines

`\bartext{<pitch>}{<text>}`, given before `\bar`, centres `<text>` over
the next bar rule, with its baseline at `<pitch>` of the top staff (a
letter or a number, as in `\zcharnote`, in treble-clef positions). It
places the flex and mediant signs of psalm tones on their bar lines:

```tex
\Notes\qu g\en\bartext{p}{$\dagger$}\bar   % or \GreDagger, \GreStar
```

Several `\bartext` before one bar are all printed; double bars, repeats
and the bar at a line end are measured as drawn.

## What changed

The lyrics package and one addition to `tex/musixtex.tex`; the rest of
MusiXTeX is CTAN's 1.41, untouched.

- `tex/musixtex.tex`: `\bartext`. `\n@wbar`, where every bar is drawn,
  boxes the bar rule when a text is pending, measures it, and centres the
  texts on it; without `\bartext` it draws the rule as before, so the
  output doesn't change.

- `tex/musixlyr.tex`: musixlyr 2.2. `\@lyric` measures a syllable from
  its anchor (the left edge of the centre plus half its width) instead of
  its middle; `\parse@melisma` and `\beginmel` no longer force melisma
  starts flush left in vowel mode; new block "Vowel centering" at the end.
  The file stays in Latin-1, as upstream.
- Also in `tex/musixlyr.tex`: every verse keeps one baseline. A verse's line
  in a lyrics column used to grow with its tallest glyph at that note (an
  accented capital, a descender in EB Garamond), shifting the whole column;
  lines now have the strut's height, measured in the verse's `\lyrlayout`
  font and, under LaTeX, again at `\begin{document}`. `\lyrfixedlinesfalse`
  (or `\def\musixlyrfixedlines{false}` before loading) restores 2.1c, and
  `tests/stanzas/` checks the baselines with `pdftotext -bbox`.
- `doc/musixlyr/mxlyrdoc.tex`, the musixlyr manual: version 2.2, a
  "Vowel centering" paragraph, and the melisma and left-justification
  text updated. Only prose changed, so it still serves as a regression
  test against 2.1c.
- Also in `tex/musixlyr.tex`: lyric ties. A new block "Lyric ties" defines
  `\setlyrictie`, `\lyrtie`, `\lyrundertie`, `\lyrovertie` and
  `\lyrdoubletie`; `\@lyric` makes the tilde print `\lyrtie` inside the
  syllable only. No regression document has a tilde in its lyrics.
- New: `tex/musixlyr-vowels.lua`, `tex/musixlyr-vowels.dat`,
  `tex/musixlyr-vowels.tex`, `doc/musixlyr/mxlyrcenter.tex`.

## Using it

Put `tex/` ahead of the system tree, for example:

```sh
export TEXINPUTS="$PWD/tex//:" LUAINPUTS="$PWD/tex//:"
musixtex -p song          # or pdftex / luatex --output-format=pdf / xetex
```

## Development

`nix develop` gives TeX Live 2026 (from
[lbssousa/texlive-nix](https://github.com/lbssousa/texlive-nix)) with
`tex/` first in `TEXINPUTS`. `just test` runs:

- `tests/vowels_test.lua`: the Lua rules;
- `tests/split-test.tex`: syllable splitting in pdfTeX, XeTeX and LuaTeX;
- `tests/tie/tie-test.tex`: lyric ties (widths, the four settings, centering) in the three engines;
- `tests/bartext/`: `\bartext` is centred on thin, double and line-end bars and sits at the height of `\zcharnote` (positions read with `\pdfsavepos`/`\savepos`), in the three engines;
- `tests/stanzas/`: every verse keeps one baseline (plain TeX in three
  engines with a `\lyrlayout` font and a tall glyph; a psalm in EB Garamond
  with pdfLaTeX), and the old behaviour is shown to fail the same check;
- `tests/regress.sh`: in syllable mode with `\musixlyrfixedlines{false}`, the fork must typeset the musixlyr
  example, `tests/vowel/piece.tex` (three engines) and the whole musixlyr
  manual (pdfLaTeX) pixel for pixel like TeX Live's musixlyr 2.1c;
- vowel mode against the images in `tests/vowel/ref` (`just update-refs`
  after an intended change).

## Following upstream

There is no upstream git repository; MusiXTeX is released on CTAN. The
`vendor` branch holds CTAN releases, unmodified (tags `ctan/<version>`);
`main` is `vendor` plus this work. For a new release:

```sh
git switch vendor
# replace the tree with the new musixtex.zip from CTAN, then
git add -A && git commit -m "Import MusiXTeX <version> from CTAN"
git tag -a ctan/<version> -m "MusiXTeX <version> from CTAN"
git switch main && git merge vendor
```

## License

MusiXTeX is GPL-2.0-or-later. The vowel centering takes its rules and
algorithm from Gregorio (GPL-3.0-or-later), so `tex/musixlyr.tex` as
modified here, `tex/musixlyr-vowels.*` and `doc/musixlyr/mxlyrcenter.tex`
are distributed under the GPL version 3 or later.
