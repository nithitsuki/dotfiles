{
  description = "Shared NixOS configuration modules";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    metrolist = {
      url = "github:MetrolistGroup/Metrolist";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hex = {
      url = "github:anomalyco/hex";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, metrolist, hex, ... }: {
    nixosModules.default = import ./nixos {
      inherit metrolist;
      hexModule = hex.nixosModules.default;
    };
  };
}
