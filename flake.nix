{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    elm2nix.url = "github:dwayne/elm2nix";
    parser = {
      url = "github:dwayne/parser/1.1.0";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, elm2nix, parser }:
    let
      system = "x86_64-linux";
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
    in
    {
      devShells.${system}.default = pkgs.mkShell {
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
    };
}
