{
  inputs = {
    nixpkgs.follows = "elm2nix/nixpkgs";
    nix-utils-src = { url = "github:dwayne/nix-utils"; flake = false; };
    elm2nix.url = "github:dwayne/elm2nix";
    parser = { url = "github:dwayne/parser/1.1.0"; flake = false; };
  };

  outputs = { self, nixpkgs, nix-utils-src, elm2nix, parser }:
    let
      lib = nixpkgs.lib;
      nixUtils = import nix-utils-src lib;
    in
    nixUtils.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [
            (final: prev: {
              elmPackages = prev.elmPackages.overrideScope (elmFinal: elmPrev: {
                elm = final.haskell.lib.compose.appendPatch ./nix/patches/allow-dwayne-kernel.patch elmPrev.elm;
              });
            })
          ];
        };
        fs = pkgs.lib.fileset;
        inherit (elm2nix.lib.elm2nix pkgs) buildElmApplication;

        parser-check-js = buildElmApplication {
          name = "parser-check-js";
          src = fs.toSource {
            root = ./.;
            fileset = fs.unions [
              ./src
              ./elm.json
            ];
          };
          elmLock = ./elm.lock;
        };

        parser-check = pkgs.runCommand "parser-check" {
          src = fs.toSource {
            root = ./.;
            fileset = fs.unions [
              ./nix/index.html
            ];
          };
        } ''
          mkdir "$out"

          cp "$src/nix/index.html" "$out"
          cp "${parser-check-js}/elm.js" "$out"
        '';

        serve-parser-check = pkgs.writeShellApplication {
          name = "serve-parser-check";
          runtimeInputs = [ pkgs.caddy ];
          text = ''
            exec caddy file-server --browse --root ${parser-check} --listen :8000
          '';
        };
      in
      {
        devShells.default = pkgs.mkShell {
          name = "parser-check";

          packages = [
            elm2nix.packages.${system}.default
            pkgs.elmPackages.elm
            pkgs.elmPackages.elm-format
            pkgs.elmPackages.elm-test
          ];

          shellHook = ''
            export PROJECT_ROOT="$PWD"
            export ELM_HOME="$PROJECT_ROOT/.elm"
            export PATH="$PROJECT_ROOT/bin:$PATH"

            elm_version="$(elm --version)"
            packages="$ELM_HOME/$elm_version/packages"
            parser_dir="$packages/dwayne/parser/1.1.0"

            if [ ! -d "$parser_dir" ]; then
              #
              # Link the package in ELM_HOME
              #
              echo "Linking the package in ELM_HOME..."

              mkdir -p "$parser_dir"
              cp -R "${parser}/." "$parser_dir"
              chmod -R u+w "$parser_dir"

              ls -al "$parser_dir"

              #
              # Generate registry.dat
              #
              echo "Generating registry.dat..."

              elm2nix registry generate -i "$PROJECT_ROOT/dev-registry.json" -o "$packages/registry.dat"

              ls -al "$packages/registry.dat"

              echo "You're all set!"
            else
              echo "The package already exists in ELM_HOME so I'm going to assume you're all set."
              echo "If you want to start from scratch then remove \"$ELM_HOME\"."
            fi
          '';
        };

        packages.default = parser-check;

        apps = {
          default = self.apps.${system}.serve-parser-check;

          serve-parser-check = {
            type = "app";
            program = lib.getExe serve-parser-check;
            meta.description = "Serve parser-check";
          };
        };
      }
    );
}
