{ config, pkgs, lib, nixos-raspberrypi, ... }:

let
  # Use the unmodified packages at the same pinned revision. These have upstream
  # binaries; the Pi-specific package variants can trigger large source builds.
  mediaPackages = nixos-raspberrypi.inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  drive = "/srv/1221_WC";
  mediaDir = "${drive}/media";
  mountUnit = "srv-1221_WC.mount";
  piaCredentials = "/var/lib/gluetun/pia.env";
  torrentConfigDir = "/var/lib/qbittorrent/qBittorrent";

  # This initial configuration contains no credentials. Later Web UI changes persist.
  initialTorrentConfig = pkgs.writeText "qbittorrent-initial.conf" ''
    [BitTorrent]
    Session\DefaultSavePath=/data/movies
    Session\TempPath=/data/incomplete
    Session\TempPathEnabled=true
    Session\Interface=tun0
    Session\InterfaceName=tun0

    [LegalNotice]
    Accepted=true

    [Preferences]
    Connection\UPnP=false
    WebUI\Address=*
    WebUI\Port=8080
    WebUI\LocalHostAuth=true
    WebUI\AuthSubnetWhitelistEnabled=false
  '';

  # qBittorrent uses Gluetun's DNS resolver in their shared network namespace.
  torrentDns = pkgs.writeText "qbittorrent-resolv.conf" ''
    nameserver 127.0.0.1
  '';
in
{
  imports = [
    ./hardware/rpi5.nix
    ../nixos-common.nix
  ];

  networking.hostName = "rpi5";
  system.stateVersion = "26.11";

  hardware.enableRedistributableFirmware = true;
  systemd.targets = {
    sleep.enable = false;
    suspend.enable = false;
    hibernate.enable = false;
    hybrid-sleep.enable = false;
    suspend-then-hibernate.enable = false;
  };

  networking.networkmanager = {
    enable = true;
  };
  boot.extraModprobeConfig = "options cfg80211 ieee80211_regdom=US";
  services = {
    jellyfin = {
      enable = true;
      package = mediaPackages.jellyfin;
      group = "users";
    };

    logind.settings.Login.IdleAction = "ignore";

    avahi = {
      enable = true;
      openFirewall = true;
      publish = {
        enable = true;
        addresses = true;
      };
    };

    samba = {
      enable = true;
      openFirewall = true;
      settings = {
        global = {
          "workgroup" = "WORKGROUP";
          "server string" = "rpi5-samba";
          "netbios name" = "rpi5";
          "security" = "user";
          "hosts allow" = "192.168.4.0/22 127.0.0.1 localhost";
          "hosts deny" = "0.0.0.0/0";
          "guest account" = "nobody";
          "map to guest" = "bad user";

          "vfs objects" = "fruit streams_xattr";
          "fruit:metadata" = "stream";
          "fruit:model" = "MacSamba";
          "fruit:posix_rename" = "yes";
          "fruit:veto_appledouble" = "no";
          "fruit:nfs_aces" = "no";
          "fruit:wipe_intentionally_left_blank_rfork" = "yes";
          "fruit:delete_empty_adfiles" = "yes";
        };

        "1221_B" = {
          "path" = "/srv/1221_B";
          "browseable" = "yes";
          "read only" = "no";
          "guest ok" = "no";
          "create mask" = "0644";
          "directory mask" = "0755";
          "force user" = "jo";
          "force group" = "users";
        };

        "1221_WC" = {
          "path" = "/srv/1221_WC";
          "browseable" = "yes";
          "read only" = "no";
          "guest ok" = "no";
          "create mask" = "0644";
          "directory mask" = "0755";
          "force user" = "jo";
          "force group" = "users";
        };
      };
    };

    samba-wsdd = {
      enable = true;
      openFirewall = true;
    };
  };

  environment.systemPackages = with pkgs; [
    hfsprogs
  ];

  fileSystems."/srv/1221_B" = {
    device = "/dev/disk/by-uuid/c0eb530e-5848-304d-b101-966ed153e367";
    fsType = "hfsplus";
    options = [
      "force"
      "rw"
      "uid=1000"
      "gid=100"
      "nofail"
      "x-systemd.automount"
      "x-systemd.idle-timeout=0"
      "x-systemd.device-timeout=30s"
    ];
  };

  fileSystems."/srv/1221_WC" = {
    device = "/dev/disk/by-uuid/2d517c58-837c-34e1-b408-654f4f911175";
    fsType = "hfsplus";
    options = [
      "force"
      "rw"
      "uid=1000"
      "gid=100"
      "nofail"
      "x-systemd.automount"
      "x-systemd.idle-timeout=0"
      "x-systemd.device-timeout=30s"
    ];
  };

  systemd.tmpfiles.rules = [
    "d /srv/1221_B 0755 jo users -"
    "d /srv/1221_WC 0755 jo users -"
    "d /var/lib/gluetun 0700 root root -"
    "d /var/lib/qbittorrent 0700 jo users -"
    "d ${torrentConfigDir} 0700 jo users -"
  ];

  # Match the existing HFS+ uid=1000/gid=100 mount options.
  users.users.jo.uid = lib.mkDefault 1000;
  assertions = [
    {
      assertion = config.users.users.jo.uid == 1000 && config.users.groups.users.gid == 100;
      message = "The Pi media services require jo/users to match the drives' uid=1000/gid=100 mount options.";
    }
  ];

  boot.kernelModules = [ "tun" ];

  # Generating Podman's TOML must not pull a Pi-specific Rust toolchain through
  # the formatter's test dependencies. Keep the Pi's 16 KiB jemalloc fix in place.
  nixpkgs.overlays = [
    (_final: _prev: { remarshal = mediaPackages.remarshal; })
  ];

  # Jellyfin HTTP and discovery, plus qBittorrent's authenticated Web UI.
  networking.firewall.allowedTCPPorts = [ 8080 8096 ];
  networking.firewall.allowedUDPPorts = [ 7359 ];

  virtualisation.podman = {
    package = mediaPackages.podman;
    extraRuntimes = [ mediaPackages.runc ];
  };

  virtualisation.oci-containers = {
    backend = "podman";
    containers = {
      gluetun = {
        image = "docker.io/qmcgaw/gluetun:v3.41.3";
        environment = {
          VPN_SERVICE_PROVIDER = "private internet access";
          VPN_TYPE = "openvpn";
          # UDP handshakes timed out on this network; try PIA's TCP transport.
          OPENVPN_PROTOCOL = "tcp";
          FIREWALL = "on";
          FIREWALL_INPUT_PORTS = "8080";
          TZ = config.time.timeZone;
        };
        # Read at runtime on the Pi; never copy VPN credentials into the Nix store.
        environmentFiles = [ piaCredentials ];
        volumes = [ "/var/lib/gluetun:/gluetun" ];
        ports = [ "127.0.0.1:18080:8080/tcp" ];
        extraOptions = [
          "--cap-add=NET_ADMIN"
          "--device=/dev/net/tun:/dev/net/tun"
          # Podman may not retain a Docker image's HEALTHCHECK metadata.
          "--health-cmd=/gluetun-entrypoint healthcheck"
          "--health-interval=30s"
          "--health-timeout=10s"
          "--health-start-period=60s"
          "--health-retries=3"
          "--health-on-failure=kill"
        ];
        # Dependents only start once Gluetun's VPN healthcheck passes.
        podman.sdnotify = "healthy";
      };

      qbittorrent = {
        image = "lscr.io/linuxserver/qbittorrent:5.3.1_v2.1.3-ls490";
        dependsOn = [ "gluetun" ];
        environment = {
          PUID = toString config.users.users.jo.uid;
          PGID = toString config.users.groups.users.gid;
          TZ = config.time.timeZone;
          UMASK = "022";
          WEBUI_PORT = "8080";
        };
        volumes = [
          "/var/lib/qbittorrent:/config"
          "${mediaDir}:/data"
          "${torrentDns}:/etc/resolv.conf:ro"
        ];
        # No separate network or host torrent ports: all peer traffic uses Gluetun.
        extraOptions = [ "--network=container:gluetun" ];
      };
    };
  };

  systemd.services = {
    media-directories = {
      description = "Create media folders on the mounted 1221_WC drive";
      requires = [ mountUnit ];
      after = [ mountUnit ];
      bindsTo = [ mountUnit ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        set -eu
        # Refuse to create media folders on the SD card if the drive is absent.
        ${pkgs.util-linux}/bin/mountpoint -q ${drive}
        if ! ${pkgs.util-linux}/bin/findmnt -rn -M ${drive} -t hfsplus -O rw > /dev/null; then
          echo "${drive} must be mounted read-write. Check the kernel log and repair an unclean HFS+ filesystem before retrying." >&2
          exit 1
        fi
        ${pkgs.coreutils}/bin/install -d -m 0755 -o jo -g users \
          ${mediaDir} ${mediaDir}/incomplete ${mediaDir}/movies ${mediaDir}/tv
      '';
    };

    jellyfin = {
      requires = [ "media-directories.service" ];
      after = [ "media-directories.service" ];
      bindsTo = [ mountUnit ];
      wantedBy = [ mountUnit ];
      unitConfig.RequiresMountsFor = [ drive ];
      serviceConfig.ReadOnlyPaths = [ mediaDir ];
    };

    podman-gluetun = {
      preStart = lib.mkBefore ''
        if [ ! -s ${piaCredentials} ]; then
          echo "Create ${piaCredentials} with OPENVPN_USER and OPENVPN_PASSWORD before starting Gluetun." >&2
          exit 1
        fi
      '';
      serviceConfig = {
        TimeoutStartSec = lib.mkForce "5min";
        RestartSec = "5s";
      };
    };

    podman-qbittorrent = {
      requires = [ "media-directories.service" ];
      after = [ "media-directories.service" ];
      bindsTo = [ "podman-gluetun.service" mountUnit ];
      partOf = [ "podman-gluetun.service" ];
      wantedBy = [ "podman-gluetun.service" mountUnit ];
      unitConfig.RequiresMountsFor = [ drive ];
      preStart = lib.mkBefore ''
        if [ ! -e ${torrentConfigDir}/qBittorrent.conf ]; then
          ${pkgs.coreutils}/bin/install -m 0600 -o jo -g users \
            ${initialTorrentConfig} ${torrentConfigDir}/qBittorrent.conf
        fi
      '';
    };

    # Forward the browser connection without exposing a container port past the
    # host firewall. HTTP headers, including qBittorrent's authentication, pass through.
    qbittorrent-web = {
      requires = [ "podman-qbittorrent.service" ];
      after = [ "podman-qbittorrent.service" ];
      serviceConfig = {
        ExecStart = "${pkgs.systemd}/lib/systemd/systemd-socket-proxyd 127.0.0.1:18080";
        DynamicUser = true;
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectHome = true;
        ProtectSystem = "strict";
      };
    };
  };

  systemd.sockets.qbittorrent-web = {
    wantedBy = [ "sockets.target" ];
    listenStreams = [ "8080" ];
  };
}
