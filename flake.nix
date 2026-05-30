{
  description = "Saul Road server flake configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    impermanence.url = "github:nix-community/impermanence";
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.0.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { 
    self, 
    nixpkgs, 
    impermanence, 
    lanzaboote, 
    sops-nix, 
    ... 
  }@inputs: {
    nixosConfigurations.saulRoad = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux"; 
      modules = [
        impermanence.nixosModules.impermanence
	lanzaboote.nixosModules.lanzaboote
	sops-nix.nixosModules.sops
	./config/impermanence.nix
        ./config/hardware-configuration.nix
        ./config/configuration.nix
      ];
    };
  };
}
