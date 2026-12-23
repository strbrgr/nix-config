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
    extras.lang.nix = {
      enable = true;
      installDependencies = true;
    };
    extras.lang.rust = {
      enable = true;
      installDependencies = true;
      installRuntimeDependencies = true;
    };
  };

  targets.darwin.defaults."com.superlogical.rex" = {
    # Font
    "Workspace.terminalFontName" = "ProggyCleanSZ Nerd Font Mono";
    "Workspace.terminalFontPointSize" = 18.0;

    # Appearance
    "Workspace.appearance" = "dark";
    "Workspace.darkThemeID" = "static-noir";
    "Workspace.lightThemeID" = "merino-light";
    "Workspace.interfaceStyle" = "blendTheme";
    "Workspace.tabIconTintMode" = "off";
    "Workspace.cursorShadersEnabled" = true;
    "Workspace.cursorShader" = "rainbow";

    # Behaviour
    "Workspace.activityGrouping" = "priority";
    "rex.agents.names-sessions" = false;
  };
}
