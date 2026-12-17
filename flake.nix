{
  description = "Multi-platform Nix configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    # Prebuilt snapshot channel of the Rex terminal multiplexer
    rex.url = "https://pkgs.superlogical.com/rex/nix/snapshot.tar.gz";
    dotfiles = {
      url = "github:wimwenigerkind/dotfiles";
      flake = false;
    };
    # Own packages that are not in nixpkgs, such as odoopack
    nur-wim = {
      url = "github:wimwenigerkind/nur-packages";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ self, nixpkgs, nix-darwin, rex, dotfiles, nur-wim }: {
    darwinConfigurations."Wim-Wenigerkinds-MacBook-Pro" = nix-darwin.lib.darwinSystem {
      specialArgs = { inherit self; };
      modules = [
        ./modules/common.nix
        ./hosts/macbook
      ];
    };

    nixosConfigurations."nixos-dell-optiplex" = nixpkgs.lib.nixosSystem {
      specialArgs = { inherit self; };
      modules = [
        ./modules/common.nix
        ./hosts/nixos-dell-optiplex
      ];
    };

    nixosConfigurations."nixos-macbookair-2011" = nixpkgs.lib.nixosSystem {
      specialArgs = { inherit self; };
      modules = [
        ./modules/common.nix
        ./hosts/nixos-macbookair-2011
      ];
    };

    nixosConfigurations."worker-cloud" = nixpkgs.lib.nixosSystem {
      specialArgs = { inherit self inputs; };
      modules = [
        ./modules/common.nix
        ./hosts/worker-cloud
      ];
    };
  };
}
