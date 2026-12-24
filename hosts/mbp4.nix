{ pkgs, ... }:
{
  # Determinate manages Nix itself
  nix.enable = false;

  nixpkgs.hostPlatform = "aarch64-darwin";

  fonts.packages = with pkgs; [
    nerd-fonts.googlesanscode
  ];

  system = {
    primaryUser = "blitz";
    stateVersion = 6;

    defaults = {
      LaunchServices = {
        LSQuarantine = false;
      };

      NSGlobalDomain = {
        AppleShowAllExtensions = true;
        ApplePressAndHoldEnabled = false;

        # 120, 90, 60, 30, 12, 6, 2
        KeyRepeat = 2;

        # 120, 94, 68, 35, 25, 15
        InitialKeyRepeat = 15;

        "com.apple.mouse.tapBehavior" = 1;
        "com.apple.sound.beep.volume" = 0.0;
        "com.apple.sound.beep.feedback" = 0;
      };

      dock = {
        autohide = true;
        show-recents = false;
        launchanim = true;
        mouse-over-hilite-stack = true;
        orientation = "bottom";
        tilesize = 48;
        persistent-apps = [
          "/System/Applications/Mail.app"
          "/Applications/Safari.app"
          "/Applications/Rex.app"
        ];
        persistent-others = [
          "/Users/blitz/Downloads"
        ];
      };

      finder = {
        _FXShowPosixPathInTitle = false;
      };

      trackpad = {
        Clicking = true;
        TrackpadThreeFingerDrag = true;
      };
    };

    keyboard = {
      enableKeyMapping = true;
      remapCapsLockToControl = true;
    };
  };

  homebrew = {
    enable = true;
    onActivation.cleanup = "check";
    brews = [ "nicotine-plus" ];
    casks = [
      "rex-app"
      "iina"
      "transmission"
      "raycast"
      "rectangle"
      "private-internet-access"
    ];
  };

  networking.computerName = "blitz";
  networking.hostName = "mbp4";

  environment.systemPackages = with pkgs; [
    git
    vim
  ];
}
