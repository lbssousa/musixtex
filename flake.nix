{
  description = "MusiXTeX fork with gregoriotex-style vowel centering of lyrics";

  nixConfig = {
    extra-substituters = [ "https://lbssousa-texlive.cachix.org" ];
    extra-trusted-public-keys = [ "lbssousa-texlive.cachix.org-1:uRToqIsCIAfEOw+7I9q2CGyL5BOLJTFtBf1bJR/ut9Q=" ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    texlive-nix = {
      url = "github:lbssousa/texlive-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, texlive-nix, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      devShells = forAllSystems (
        pkgs:
        let
          tl = texlive-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system}.texlive;
          # The system musixtex stays installed: the regression tests compare
          # the fork against it.
          tex = tl.withPackages (ps: [
            ps.scheme-basic
            ps.musixtex
            ps.musixtex-fonts
            ps.helvetic
            ps.times
            ps.cm-super
            ps.lm
            ps.luaotfload
            ps.ebgaramond
            ps.fontaxes
            ps.mweights
            ps.xkeyval
            ps.luatex
            ps.xetex
          ]);
        in
        {
          default = pkgs.mkShell {
            packages = [
              tex
              pkgs.poppler-utils
              pkgs.imagemagick
              pkgs.just
            ];
            # the fork's tex/ comes before the system tree
            shellHook = ''
              root=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
              export TEXINPUTS="$root/tex//:"
              export LUAINPUTS="$root/tex//:"
            '';
          };
        }
      );
    };
}
