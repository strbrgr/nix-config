{ pkgs, primaryUser, ... }:
{
  # Determinate manages Nix itself
  nix.enable = false;

  nixpkgs.hostPlatform = "aarch64-darwin";

  fonts.packages = with pkgs; [
    nerd-fonts.googlesanscode
  ];

  # touch ID for sudo
  security.pam.services.sudo_local.touchIdAuth = true;

  system = {
    inherit primaryUser;
    stateVersion = 6;
    startup.chime = false;

    defaults = {
      LaunchServices = {
        LSQuarantine = false;
      };

      NSGlobalDomain = {
        AppleShowAllExtensions = true;
        ApplePressAndHoldEnabled = false;
        NSAutomaticSpellingCorrectionEnabled = false;
        NSAutomaticCapitalizationEnabled = false;
        NSAutomaticPeriodSubstitutionEnabled = false;
        NSAutomaticWindowAnimationsEnabled = false;

        # 120, 90, 60, 30, 12, 6, 2
        KeyRepeat = 2;

        # 120, 94, 68, 35, 25, 15
        InitialKeyRepeat = 25;

        "com.apple.mouse.tapBehavior" = 1;
        "com.apple.sound.beep.volume" = 0.0;
        "com.apple.sound.beep.feedback" = 0;
        "com.apple.trackpad.scaling" = 3.0;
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
          "/Users/${primaryUser}/Downloads"
        ];
      };

      finder = {
        AppleShowAllFiles = true; # hidden files
        AppleShowAllExtensions = true; # file extensions
        _FXShowPosixPathInTitle = true; # title bar full path
        ShowPathbar = true; # breadcrumb nav at bottom
        ShowStatusBar = true; # file count & disk space
      };

      trackpad = {
        Clicking = true;
        # Horizontal swipe (between Spaces / full-screen apps)
        # 0 = disable, 1 = swipe between pages, 2 = swipe between full-screen apps/Spaces
        TrackpadThreeFingerHorizSwipeGesture = 2;
        # Vertical swipe (up = Mission Control, down = App Exposé): 0 = disable, 2 = enable
        TrackpadThreeFingerVertSwipeGesture = 2;
        # Must be explicitly false: three-finger drag overrides the swipes above,
        # and removing the line leaves the old value in place
        TrackpadThreeFingerDrag = false;
      };

      CustomUserPreferences = {
        "com.apple.symbolichotkeys" = {
          AppleSymbolicHotKeys = {
            # "27" = Move focus to next window -> Option + C
            "27" = {
              enabled = true;
              value = {
                type = "standard";
                parameters = [
                  99
                  8
                  524288
                ];
              };
            };
          };
        };
        "com.knollsoft.Rectangle" = {
          hideMenubarIcon = true;
        };

        "com.apple.symbolichotkeys" = {
          AppleSymbolicHotKeys = {
            "164" = {
              enabled = true;
              value = {
                parameters = [
                  1048592
                  (-1048593) # overflow
                ];
                type = "modifier";
              };
            };
          };
        };

        "com.apple.Safari" = {
          AlwaysRestoreSessionAtLaunch = true;
        };
      };

      universalaccess.reduceMotion = true;

    };

    keyboard = {
      enableKeyMapping = true;
      remapCapsLockToControl = true;
    };
  };

  homebrew = {
    enable = true;
    onActivation.cleanup = "zap";
    brews = [ "nicotine-plus" ];
    casks = [
      "rex-app"
      "iina"
      "transmission"
      "raycast"
      "rectangle"
      "private-internet-access"
      "claude"
    ];
    masApps = {
      "wBlock" = 6746388723;
      "Vimari" = 1480933944;
    };
  };

  networking.computerName = primaryUser;
  networking.hostName = "mbp4";

  environment.systemPackages = with pkgs; [
    git
    vim
  ];
}
