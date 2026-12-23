{ pkgs, ... }:
{
  # Determinate manages Nix itself
  nix.enable = false;

  nixpkgs.hostPlatform = "aarch64-darwin";
  system.primaryUser = "blitz";
  system.stateVersion = 6;

  fonts.packages = with pkgs; [
    nerd-fonts.proggy-clean-tt
  ];

  system.keyboard = {
    enableKeyMapping = true;
    remapCapsLockToControl = true;
  };

  homebrew = {
    enable = true;
    onActivation.cleanup = "check";
    casks = [ "rex-app" ];
  };

  networking.computerName = "blitz";
  networking.hostName = "mbp4";

  environment.systemPackages = with pkgs; [
    git
    vim
  ];
}
