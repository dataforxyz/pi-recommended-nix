{
  description = "Pi with recommended extensions, packaged as a Nix overlay/dev shell";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      recommendedPiPackages = [
        "npm:pi-rtk-optimizer@0.7.1"
        "npm:pi-extensions@0.1.40"
        "npm:pi-smart-voice-notify@0.4.0"
        "npm:pi-image-tools@1.1.0"
        "npm:pi-must-have-extension@0.4.12"
        "npm:pi-observational-memory@2.4.1"
        "npm:pi-intercom@0.6.0"
        "npm:pi-subagents@0.24.2"
      ];

      overlay = final: prev:
        let
          settingsJson = final.writeText "pi-recommended-settings.json" (builtins.toJSON {
            packages = recommendedPiPackages;
          });

          packageArgs = final.lib.escapeShellArgs recommendedPiPackages;
        in
        {
          # One-time project-local installer. It keeps the exact Pi/RTK versions in
          # .pi/npm-cli and installs the extension packages into project-local .pi/.
          pi-recommended-install = final.writeShellApplication {
            name = "pi-recommended-install";
            runtimeInputs = [ final.nodejs final.git final.coreutils ];
            text = ''
              set -euo pipefail

              mkdir -p .pi

              if [ ! -e .pi/settings.json ]; then
                cp ${settingsJson} .pi/settings.json
                chmod u+w .pi/settings.json
              fi

              echo "Installing Pi 0.74.0 and RTK 4.2.0 into .pi/npm-cli ..."
              npm install --prefix .pi/npm-cli \
                @earendil-works/pi-coding-agent@0.74.0 \
                rtk@4.2.0

              export PATH="$PWD/.pi/npm-cli/node_modules/.bin:$PATH"
              # Some recommended packages still declare older Pi peer names/ranges.
              # Runtime works with current Pi, but npm needs legacy peer resolution.
              export npm_config_legacy_peer_deps=true

              echo "Installing recommended Pi packages into project-local .pi/ ..."
              for pkg in ${packageArgs}; do
                pi install -l "$pkg"
              done

              echo
              echo "Done. Run: pi-recommended"
              echo "Pi binary:  $PWD/.pi/npm-cli/node_modules/.bin/pi"
              echo "RTK binary: $PWD/.pi/npm-cli/node_modules/.bin/rtk"
            '';
          };

          # Wrapper to run the project-local pinned Pi when installed, falling back
          # to npx for first-run convenience.
          pi-recommended = final.writeShellApplication {
            name = "pi-recommended";
            runtimeInputs = [ final.nodejs final.git final.coreutils ];
            text = ''
              set -euo pipefail

              mkdir -p .pi
              if [ ! -e .pi/settings.json ]; then
                cp ${settingsJson} .pi/settings.json
                chmod u+w .pi/settings.json
              fi

              if [ -x "$PWD/.pi/npm-cli/node_modules/.bin/pi" ]; then
                export PATH="$PWD/.pi/npm-cli/node_modules/.bin:$PATH"
                exec "$PWD/.pi/npm-cli/node_modules/.bin/pi" "$@"
              fi

              echo "Note: run 'pi-recommended-install' once for a pinned local install." >&2
              exec npm exec --yes --package @earendil-works/pi-coding-agent@0.74.0 -- pi "$@"
            '';
          };
        };
    in
    {
      overlays.default = overlay;

      packages = forAllSystems (pkgs:
        let
          pkgs' = import nixpkgs {
            system = pkgs.stdenv.hostPlatform.system;
            overlays = [ self.overlays.default ];
          };
        in
        {
          default = pkgs'.pi-recommended;
          pi-recommended = pkgs'.pi-recommended;
          pi-recommended-install = pkgs'.pi-recommended-install;
        });

      devShells = forAllSystems (pkgs:
        let
          pkgs' = import nixpkgs {
            system = pkgs.stdenv.hostPlatform.system;
            overlays = [ self.overlays.default ];
          };
        in
        {
          default = pkgs'.mkShell {
            packages = [
              pkgs'.nodejs
              pkgs'.git
              pkgs'.pi-recommended
              pkgs'.pi-recommended-install
            ];

            shellHook = ''
              export PATH="$PWD/.pi/npm-cli/node_modules/.bin:$PATH"
              echo "Pi recommended dev shell"
              echo "  1. Run once: pi-recommended-install"
              echo "  2. Start Pi: pi-recommended"
            '';
          };
        });
    };
}
