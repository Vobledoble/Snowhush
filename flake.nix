{
  description = "Snowhush, patched to settle snow on a Quickshell shell's own surfaces on Hyprland";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      rev = self.shortRev or "dirty";
      # Snowhush is not free software, so only it is let through here: `nix run`
      # and `nix build` work without allowing every unfree package.
      forAll =
        f:
        nixpkgs.lib.genAttrs systems (
          system:
          f (
            import nixpkgs {
              inherit system;
              config.allowUnfreePredicate = p: nixpkgs.lib.getName p == "snowhush";
            }
          )
        );
    in
    {
      packages = forAll (pkgs: rec {
        snowhush = pkgs.callPackage ./package.nix { inherit rev; };
        default = snowhush;
      });

      # For pkgs.snowhush in a NixOS or home-manager config. That config has to
      # allow the package, see the README.
      overlays.default = final: prev: {
        snowhush = final.callPackage ./package.nix { inherit rev; };
      };
    };
}
