# Recipes run inside the flake's dev shell.

# list recipes
default:
    @just --list

# run every test (Lua rules, TeX splitting, regression, reference images)
test:
    nix develop --accept-flake-config --command tests/all.sh

# rewrite the reference images after an intended change in vowel mode
update-refs:
    nix develop --accept-flake-config --command tests/all.sh --update

# typeset a file through the 3-pass route: just typeset pdftex file.tex
typeset engine file outdir=".":
    nix develop --accept-flake-config --command tests/run.sh {{ engine }} {{ file }} {{ outdir }}
