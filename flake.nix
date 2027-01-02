{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nether-ward = {
      url = "github:shanmukha-sai-chinnam/nether-ward";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    nixpkgs,
    nixos-wsl,
    git-hooks,
    nether-ward,
    ...
  }: let
    values = import ./lib/values.nix;
    system = values.system.platform;
    pkgs = import nixpkgs {
      inherit system;
      config = {
        allowUnfree = true;
      };
    };
    monorepoPkgs = import ./pkgs {inherit pkgs;};
    hostName = values.system.hostname;
    userName = values.identity.username;

    preCommitCheck = git-hooks.lib.${system}.run {
      src = ./.;
      hooks = {
        alejandra.enable = true;
        statix.enable = true;
        deadnix.enable = true;
      };
    };
  in {
    packages.${system} =
      monorepoPkgs
      // {
        nether-ward = nether-ward.packages.${system}.default;
      };

    nixosConfigurations = rec {
      nixos = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = {
          inherit
            nether-ward
            hostName
            userName
            values
            ;
        };
        modules = [
          nixos-wsl.nixosModules.default
          ./modules/configuration.nix
        ];
      };
      NixOS = nixos;
    };

    checks.${system} = {
      pre-commit-check = preCommitCheck;
    };

    formatter.${system} = pkgs.alejandra;
  };
}
