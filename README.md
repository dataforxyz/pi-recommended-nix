# Pi Recommended Extensions for Nix

This flake provides a Nix overlay, dev shell, and helper commands for running Pi with a pinned set of recommended extensions.

Pinned versions:

- `@earendil-works/pi-coding-agent@0.74.0`
- `rtk@4.2.0`
- `pi-rtk-optimizer@0.7.1`
- `pi-extensions@0.1.40`
- `pi-smart-voice-notify@0.4.0`
- `pi-image-tools@1.1.0`
- `pi-must-have-extension@0.4.12`
- `pi-observational-memory@2.4.1`
- `pi-intercom@0.6.0`
- `pi-subagents@0.24.2`

## Quick start from a local checkout

```bash
nix develop
pi-recommended-install   # one-time install into this project's .pi/
pi-recommended           # run Pi with the recommended packages
```

## Quick start from GitHub

```bash
mkdir my-pi-project
cd my-pi-project
nix run github:dataforxyz/pi-recommended-nix#pi-recommended-install
nix run github:dataforxyz/pi-recommended-nix#pi-recommended
```

Or enter the dev shell:

```bash
nix develop github:dataforxyz/pi-recommended-nix
pi-recommended-install
pi-recommended
```

## NixOS requirements

This works on NixOS as long as flakes are enabled.

Temporary per-command flags:

```bash
nix --extra-experimental-features 'nix-command flakes' develop github:dataforxyz/pi-recommended-nix
```

Permanent `/etc/nixos/configuration.nix` setting:

```nix
{
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
}
```

Then run:

```bash
sudo nixos-rebuild switch
```

## What gets installed where?

The Nix flake provides wrapper commands, Node.js, Git, and a dev shell. The helper command installs Pi, RTK, and Pi extensions project-locally under:

```text
.pi/
.pi/npm-cli/
```

It does **not** modify your global `~/.pi/agent/settings.json` package list.

## Commands exposed by the flake

- `pi-recommended-install` — one-time project-local installer
- `pi-recommended` — starts Pi using the project-local pinned install when available

Flake outputs:

- `overlays.default`
- `packages.<system>.pi-recommended`
- `packages.<system>.pi-recommended-install`
- `devShells.<system>.default`

## Notes

This is a pragmatic Nix wrapper/dev-shell setup. The wrapper itself is built by Nix, but the Pi/npm packages are installed into `.pi/` by npm and Pi, so first install needs network access.

The installer sets `npm_config_legacy_peer_deps=true` because a few current Pi extensions still declare older Pi peer dependency names/ranges even though they run with current Pi.

A fully hermetic Nix packaging of every npm package would require fixed-output hashes or generated npm dependency locks for all packages.
