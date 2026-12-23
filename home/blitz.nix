{ pkgs, ... }:
{
  home.stateVersion = "26.11";

  programs.git = {
    enable = true;
    settings = {
      user.name = "Jochen Stierberger";
      user.email = "jocsti@web.de";
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
      alias.st = "status";
    };
    ignores = [ ".DS_Store" ];
  };

  programs.lazyvim = {
    enable = true;
    extras.lang.nix.enable = true;
    extras.lang.rust = {
      enable = true;
      installDependencies = true;        
      installRuntimeDependencies = true;
    };
    extraPackages = with pkgs; [ nixd alejandra ];
  };
}