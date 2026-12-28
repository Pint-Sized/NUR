{
  description = "My personal Nix packages, icons, and themes";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };
        in
        {
          wlogout-icons = pkgs.callPackage ./pkgs/data/wlogout-icons/icons { };
          sddm-theme = pkgs.callPackage ./pkgs/data/sddm-themes/homeless { };
          chevron = pkgs.callPackage ./pkgs/data/chevron/chevron { };
          claude-desktop = pkgs.callPackage ./pkgs/apps/claude-desktop { };
          codex-desktop = pkgs.callPackage ./pkgs/apps/codex-desktop { };
          robocode =pkgs.callPackage ./pkgs/apps/robocode { };
        }
      );
    };
}
