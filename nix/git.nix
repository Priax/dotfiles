{
  programs.git = {
    enable = true;
    package = null;
    settings = {
      user = {
        name = "Priax";
        email = "priax.xairp@gmail.com";
      };
      init.defaultBranch = "main";
      diff.tool = "nvimdiff";
      merge.tool = "codediff";
      mergetool = {
        keepBackup = false;
        prompt = false;
        codediff.cmd = ''nvim "$MERGED" -c "CodeDiff --exit-on-close merge \"$MERGED\""'';
      };
    };
  };
}
