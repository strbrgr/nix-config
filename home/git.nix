{ ... }: {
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
}
