# NixOS configuration

Shared NixOS modules for the desktop setup. Machine-specific files stay in
`/etc/nixos` so disk UUIDs, hostnames and local passwords are not committed.

## Use on a new machine

Generate the hardware and loader config on the installed system:

```bash
nixos-generate-config
```

Create `/etc/nixos/flake.nix`:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    dotfiles.url = "github:nithitsuki/dotfiles";
  };

  outputs = { nixpkgs, dotfiles, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./hardware-configuration.nix
        ./host.nix
        dotfiles.nixosModules.default
      ];
    };
  };
}
```

Copy `nixos/host.nix.example` to `/etc/nixos/host.nix` and fill in
`dotfiles.username`, `networking.hostName` and the boot loader section (take
that from the generated `configuration.nix`; do not import the generated
`configuration.nix` itself). The shared modules create that user account and
configure the desktop, packages and services. If you test against a local
checkout, use `path:/home/you/dotfiles` for the `dotfiles` input. Then rebuild:

```bash
sudo nixos-rebuild switch --flake /etc/nixos#myhost
```

The `nixos` directory is not a stow package; `run.sh` and `run.ps1` skip it.

## Options

- `dotfiles.username` (required): primary user account name.
- `dotfiles.homeDirectory`: home directory, defaults to `/home/<username>`.
- `dotfiles.initialPassword`: optional initial password. Keep this in your local
  `host.nix` only, or leave it unset and set the password after install.
- `dotfiles.linger`: keep user services running without an active login.
- `dotfiles.passwordlessSudo`: defaults to `true`.
- `dotfiles.timeZone`: defaults to `Asia/Kolkata`.
- `dotfiles.enableSyncthing`: defaults to `true`.

## Machine-specific pieces

The shared modules deliberately exclude osaka-only and hardware-specific
settings: disk mounts and UUIDs, the boot loader, CPU/GPU drivers and microcode,
kernel modules, the Windows VM, AeroThemePlasma, Sunshine game streaming and
OpenRGB. Add those in your local `host.nix` and `hardware-configuration.nix`.
