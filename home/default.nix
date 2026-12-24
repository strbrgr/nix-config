{ primaryUser, ... }:
{
  imports = [
    ./shell.nix
    ./git.nix
  ];

  home = {
    username = primaryUser;
    stateVersion = "26.11";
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
    plugins.colorscheme = ''
      return {
        { "ellisonleao/gruvbox.nvim" },
        {
          "LazyVim/LazyVim",
          opts = { colorscheme = "gruvbox" },
        },
      }
    '';
  };

  targets.darwin.defaults."com.superlogical.rex" = {
    # Font
    "Workspace.terminalFontName" = "GoogleSansCode NFM";
    "Workspace.terminalFontPointSize" = 18.0;

    # Appearance
    "Workspace.appearance" = "dark";
    "Workspace.darkThemeID" = "static-noir";
    "Workspace.lightThemeID" = "merino-light";
    "Workspace.interfaceStyle" = "blendTheme";
    "Workspace.tabIconTintMode" = "off";
    "Workspace.cursorShadersEnabled" = true;
    "Workspace.cursorShader" = "rainbow";
    hideMenubarIcon = true;

    # Behaviour
    "Workspace.activityGrouping" = "priority";
    "rex.agents.names-sessions" = false;
  };
}
