{
  description = "Nix development shell for pret/pokeemerald";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      forAllSystems =
        f:
        nixpkgs.lib.genAttrs systems (
          system:
          f (import nixpkgs {
            inherit system;
          })
        );

      hostTools =
        pkgs:
        [
          pkgs.gnumake
          pkgs.pkg-config
          pkgs.gcc
          pkgs.perl
          pkgs.git
        ];

      libraries =
        pkgs:
        [
          pkgs.zlib
          pkgs.libpng
        ];

      armToolchain =
        pkgs:
        [
          pkgs.gcc-arm-embedded
        ];
    in
    {
      packages = forAllSystems (pkgs: {
        default = pkgs.stdenv.mkDerivation {
          pname = "pokeemerald-modern";
          version = "git";
          src = ./.;

          nativeBuildInputs = hostTools pkgs ++ armToolchain pkgs;
          buildInputs = libraries pkgs;

          dontConfigure = true;

          buildPhase = ''
            runHook preBuild
            export DEVKITARM=
            make modern -j$NIX_BUILD_CORES
            runHook postBuild
          '';

          installPhase = ''
            runHook preInstall
            mkdir -p $out
            cp pokeemerald_modern.gba pokeemerald_modern.elf pokeemerald_modern.map $out/
            runHook postInstall
          '';
        };
      });

      devShells = forAllSystems (
        pkgs:
        {
          default = pkgs.mkShell {
            packages = hostTools pkgs ++ libraries pkgs ++ armToolchain pkgs;

            shellHook = ''
              export DEVKITARM=
            '';
          };
        }
      );

      checks = forAllSystems (pkgs: {
        tools = pkgs.stdenv.mkDerivation {
          pname = "pokeemerald-tools";
          version = "git";
          src = ./.;

          nativeBuildInputs = hostTools pkgs;
          buildInputs = libraries pkgs;

          dontConfigure = true;

          buildPhase = ''
            runHook preBuild
            make tools -j$NIX_BUILD_CORES
            runHook postBuild
          '';

          installPhase = ''
            runHook preInstall
            mkdir -p $out/bin
            cp \
              tools/bin2c/bin2c \
              tools/gbafix/gbafix \
              tools/gbagfx/gbagfx \
              tools/jsonproc/jsonproc \
              tools/mapjson/mapjson \
              tools/mid2agb/mid2agb \
              tools/preproc/preproc \
              tools/ramscrgen/ramscrgen \
              tools/rsfont/rsfont \
              tools/scaninc/scaninc \
              tools/wav2agb/wav2agb \
              $out/bin/
            runHook postInstall
          '';
        };
      });
    };
}
