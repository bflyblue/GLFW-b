{
  description = "GLFW-b";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-25.11";
    bindings-GLFW = {
      url = "github:bflyblue/bindings-GLFW/flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, nixpkgs, bindings-GLFW, ... }:
    let
      supportedSystems = [ "x86_64-linux" "aarch64-darwin" ];
      forallSystems =
        f:
        nixpkgs.lib.genAttrs supportedSystems (
          system:
          f (rec {
            inherit system;
            pkgs = nixpkgsFor system;
            haskellPackages = hpkgsFor system pkgs;
          })
        );
      nixpkgsFor = system: import nixpkgs { inherit system; };
      hpkgsFor =
        system: pkgs:
        pkgs.haskell.packages.ghc912.override {
          overrides = self: super: {
            bindings-GLFW = bindings-GLFW.packages.${system}.bindings-GLFW;
            GLFW-b = pkgs.haskell.lib.overrideCabal
              (self.callCabal2nix "GLFW-b" ./. { })
              (drv: {
                doCheck = false; # tests require a display server
              });
          };
        };
    in
    {
      packages = forallSystems (
        {
          system,
          pkgs,
          haskellPackages,
        }:
        {
          GLFW-b = haskellPackages.GLFW-b;
          default = self.packages.${system}.GLFW-b;
        }
      );
      devShells = forallSystems (
        {
          system,
          pkgs,
          haskellPackages,
        }:
        {
          GLFW-b = haskellPackages.shellFor {
            packages = p: [ self.packages.${system}.GLFW-b ];
            buildInputs = with haskellPackages; [
              cabal-install
            ];
          };
          default = self.devShells.${system}.GLFW-b;
        }
      );
    };
}
