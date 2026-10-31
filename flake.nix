{
  description = "Saul Road server flake configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    impermanence.url = "github:nix-community/impermanence";
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.0.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    claude-code = {
      url = "github:sadjow/claude-code-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { 
    self, 
    nixpkgs, 
    impermanence, 
    lanzaboote, 
    agenix, 
    disko,
    claude-code,
    ... 
  }@inputs: {
    nixosConfigurations = {
      saulRoad = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux"; 
        modules = [
          impermanence.nixosModules.impermanence
	  lanzaboote.nixosModules.lanzaboote
  
	  agenix.nixosModules.default
	  {
            environment.systemPackages = [
              agenix.packages.x86_64-linux.default
              claude-code.packages.x86_64-linux.default
            ];
          }
  
	  ./config/impermanence.nix
          ./config/hardware-configuration.nix
          ./config/configuration.nix
        ];
      };
    };
  };
}
