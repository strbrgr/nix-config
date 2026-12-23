# Pi media setup

`hosts/rpi5.nix` configures Jellyfin and qBittorrent in the existing flake. qBittorrent shares Gluetun's PIA VPN network; Jellyfin, SSH, and Samba use the normal LAN connection.

## 1. Add PIA credentials on the Pi

From the Mac:

```bash
ssh -t rpi5 'sudo install -d -m700 /var/lib/gluetun && sudo touch /var/lib/gluetun/pia.env && sudo chmod 600 /var/lib/gluetun/pia.env && sudo vim /var/lib/gluetun/pia.env'
```

Enter these two lines with your PIA VPN login, then save and exit Vim (`Esc`, `:wq`, Enter):

```text
OPENVPN_USER=your_pia_username
OPENVPN_PASSWORD=your_pia_password
```

This file stays on the Pi, outside the repository and Nix store. Gluetun uses PIA's OpenVPN integration; no downloaded WireGuard configuration is needed. See [Gluetun's PIA instructions](https://github.com/qdm12/gluetun-wiki/blob/main/setup/providers/private-internet-access.md).

## 2. Sync and rebuild

Connect `1221_WC`, then run from the Mac:

```bash
rsync -av --exclude='.git' --exclude='result' ~/Code/nix-config/ rpi5:~/nix-config/
ssh -t rpi5 "cd ~/nix-config && sudo nixos-rebuild switch --flake .#rpi5 --option experimental-features 'nix-command flakes'"
```

Initial startup pulls the two container images and may take several minutes. qBittorrent waits for a healthy VPN and a mounted drive.

## 3. Configure the web apps

- qBittorrent: **http://rpi5.local:8080**. Log in as `admin`; retrieve the temporary password locally with `ssh -t rpi5 'sudo podman logs qbittorrent'`. Set a permanent password immediately. See [the image's login instructions](https://docs.linuxserver.io/images/docker-qbittorrent/#application-setup).
- Jellyfin: **http://rpi5.local:8096**. Complete the setup wizard and add a Movies library at `/srv/1221_WC/media/movies`. Optionally add TV Shows at `/srv/1221_WC/media/tv`.
- Roku: install **Jellyfin**, add the server `http://rpi5.local:8096`, and sign in with the Jellyfin account you created. If the Roku cannot resolve `.local`, enter the Pi's current IP instead.

qBittorrent saves completed downloads to `/data/movies` (the same Movies folder on the host). Partial downloads go to `/data/incomplete`. For TV downloads, choose `/data/tv`. Keep **Advanced → Network interface** set to `tun0`; the initial configuration sets this automatically. Downloads and seeding continue while the Mac is off.

Jellyfin reads the completed library and cannot modify the media files through its service. On the Pi 5, prefer files the Roku can **Direct Play**; CPU video transcoding, especially 4K, is a poor fit. See [Jellyfin's hardware guidance](https://jellyfin.org/docs/general/administration/hardware-selection/).

## 4. Verify before adding torrents

On the Pi:

```bash
sudo podman exec gluetun /gluetun-entrypoint healthcheck
sudo podman exec qbittorrent curl -fsS https://api.ipify.org
curl -fsS https://api.ipify.org
```

The container should show a PIA exit address. The host should show the normal ISP address unless it separately uses a VPN. Confirm `tun0` is selected in qBittorrent.

With no torrents running, test a VPN outage:

```bash
sudo podman exec gluetun ip link set tun0 down
sudo podman exec qbittorrent curl --connect-timeout 5 --max-time 10 -fsS https://api.ipify.org
```

The request should fail while the tunnel is down, or the container may stop. Gluetun can reconnect automatically; if it has already recovered, this is not a conclusive outage test. Restore the stack with:

```bash
sudo systemctl restart podman-gluetun.service
```

Check that qBittorrent starts again and that the healthcheck passes. A full stop of `podman-gluetun.service` should also stop qBittorrent. Keep both web apps on your home network.

## Troubleshooting

The Pi's 16 KiB page-size support changes some package hashes. The media runtime and TOML formatter use unmodified packages from the same pinned Nixpkgs revision so they can use upstream binaries. If a rebuild starts compiling Rust or FFmpeg, check that the latest `hosts/rpi5.nix` has been synced before retrying.

### Read-only HFS+ drive

If the kernel reports `Filesystem was not cleanly unmounted`, Linux mounts the volume read-only even though `rw` is configured. Check and repair the volume before using it for downloads; a forced remount is not a repair.

The Pi has `fsck.hfsplus` installed. To check `1221_WC` on the Pi without making repairs, close Finder shares and run:

```bash
ssh -t rpi5 'sudo systemctl stop samba-smbd.service jellyfin.service podman-qbittorrent.service media-directories.service srv-1221_WC.automount srv-1221_WC.mount && sudo fsck.hfsplus -fn /dev/disk/by-uuid/2d517c58-837c-34e1-b408-654f4f911175'
```

Review the check's result before choosing a repair operation. Leave the volume unmounted while deciding the next step; this command deliberately does not enable write repairs.

Alternatively, use Disk Utility on a Mac as follows.

Close the Finder shares. Before unplugging the USB enclosure, stop Samba and unmount both drives (the enclosure may contain both):

```bash
ssh -t rpi5 'sudo systemctl stop podman-gluetun.service samba-smbd.service srv-1221_B.automount srv-1221_WC.automount srv-1221_B.mount srv-1221_WC.mount'
```

If unmounting fails because the drive is busy, close the programs using it and retry. Connect the enclosure to the Mac, run **Disk Utility → First Aid** on `1221_WC`, and follow any reported repair steps. See [Apple's repair guide](https://support.apple.com/guide/disk-utility/repair-a-storage-device-dskutl1040/mac). Eject the disks cleanly before reconnecting the enclosure to the Pi.

Then restore the automounts and Samba, sync the current config, and rebuild:

```bash
ssh -t rpi5 'sudo systemctl start srv-1221_B.automount srv-1221_WC.automount samba-smbd.service'
rsync -av hosts/rpi5.nix rpi5:~/nix-config/hosts/
ssh -t rpi5 "cd ~/nix-config && sudo nixos-rebuild switch --flake .#rpi5 --option experimental-features 'nix-command flakes'"
```

Run the rsync command from the local repository root. If First Aid cannot repair the volume, keep it read-only and address the drive problem before enabling downloads.

### Service status

The switch can wait up to five minutes for Gluetun to become healthy. Repeated `TLS key negotiation failed` messages mean the VPN handshake is timing out; they do not by themselves prove that the password is wrong. The config uses PIA's TCP transport after UDP handshakes timed out. If a switch is waiting on Gluetun, stop `podman-gluetun.service` from another SSH session to release the pending start job, then address the reported connection error before retrying.

```bash
df -h / /tmp
systemctl status media-directories jellyfin podman-gluetun podman-qbittorrent qbittorrent-web.socket
journalctl -u podman-gluetun -u podman-qbittorrent -n 60 --no-pager
findmnt /srv/1221_WC
```

PIA port forwarding is not enabled; downloads can work without it, though incoming peer connectivity may be limited. No router port forwarding is required for this setup.
