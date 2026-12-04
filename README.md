# Nix Config

## `Wim-Wenigerkinds-MacBook-Pro`

```bash
sudo stow .
```

```bash
sudo darwin-rebuild switch --flake .#Wim-Wenigerkinds-MacBook-Pro
```

## `nixos-dell-optiplex`

```bash
sudo nixos-rebuild switch --flake .#nixos-dell-optiplex
```

## `nixos-macbookair-2011`

```bash
sudo nixos-rebuild switch --flake .#nixos-macbookair-2011
```

## `worker-cloud`

VM for long running agent tasks, reachable over Netbird.

```bash
sudo nixos-rebuild switch --flake .#worker-cloud
```
