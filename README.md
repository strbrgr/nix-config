# My Nix Configs

## SSH setup

Add to `~/.ssh/config` on the Mac:

```sshconfig
Host rpi5
  HostName rpi5.local
  User jo
  IdentityFile ~/.ssh/id_ed25519_strbrgr
  IdentitiesOnly yes
```

Connect with `ssh rpi5`. Use `rpi5.local` so DHCP address changes don't break connections. Both devices must be on the same local network with mDNS allowed.

If Avahi isn't running yet, temporarily use the Pi's IP as `HostName` (find it with `ip -4 addr` on the Pi), deploy, then restore `rpi5.local`.

## Sync and rebuild

Run on the Mac; enter `jo`'s Pi password when sudo prompts:

```bash
rsync -av --exclude='.git' --exclude='result' ~/Code/nix-config/ rpi5:~/nix-config/
ssh -t rpi5 \
  "cd ~/nix-config && sudo nixos-rebuild switch --flake .#rpi5 --option experimental-features 'nix-command flakes'"
```

## Samba shares

Finder → **Go → Connect to Server**:

```text
smb://rpi5.local/1221_B
smb://rpi5.local/1221_WC
```

Drives mount on first access. Samba allows clients on `192.168.4.0/22`; update `hosts allow` in `hosts/rpi5.nix` if the LAN changes.

## Media streaming

[Set up PIA, qBittorrent, and Jellyfin](docs/rpi5-media.md). Media lives on `1221_WC`.

- Downloads: `http://rpi5.local:8080`
- Jellyfin: `http://rpi5.local:8096` (also used by the Roku app)

## Quick checks

Run on the Mac:

```bash
ssh rpi5 'lsblk -f'
ssh rpi5 'findmnt -t hfsplus'
ssh rpi5 'journalctl -u samba-smbd -n 30 --no-pager'
```

## SD image

Build on ARM Linux or with an ARM Linux remote builder:

```bash
nix build .#nixosConfigurations.rpi5-image.config.system.build.sdImage
```

Output: `result/sd-image/`. Decompress `.img.zst` before flashing if needed.
