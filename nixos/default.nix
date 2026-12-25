# Shared NixOS configuration modules.
{ metrolist, hexModule }:
{ lib, ... }:
{
  imports = [
    ./system.nix
    ./desktop.nix
    (import ./packages.nix { inherit metrolist; })
  ] ++ lib.optional (hexModule != null) hexModule;
}
