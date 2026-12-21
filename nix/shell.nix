{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  sessionVars = "${config.home.profileDirectory}/etc/profile.d/hm-session-vars.sh";
in
{
  home = {
    sessionVariables = {
      GOPATH = "$HOME/go";
      GOTOOLCHAIN = "auto";
      BUN_INSTALL = "$HOME/.bun";
      EDITOR = "nvim";
      NPM_CONFIG_PREFIX = "$HOME/.local";
    }
    // lib.optionalAttrs isDarwin {
      HOMEBREW_PREFIX = "/opt/homebrew";
      HOMEBREW_CELLAR = "/opt/homebrew/Cellar";
      HOMEBREW_REPOSITORY = "/opt/homebrew";
    };

    sessionPath = [
      "$HOME/.local/bin"
      "$HOME/bin"
      "$HOME/.bun/bin"
      "$HOME/.ghcup/bin"
      "$HOME/.deno/bin"
      "$HOME/.cargo/bin"
    ]
    ++ lib.optionals isDarwin [
      "/opt/homebrew/bin"
      "/opt/homebrew/sbin"
    ];

    sessionVariablesExtra = ''
      export PATH="$PATH:$GOPATH/bin:$HOME/.cabal/bin"
      # Android en ligne de commande, sans Android Studio (Linux)
      if [ -d "$HOME/Android/Sdk" ]; then
        export ANDROID_HOME="$HOME/Android/Sdk"
        # React Native compile avec un JDK 17
        export JAVA_HOME="$HOME/.local/share/jdk/jdk-17.0.21.1+2"
        # scrcpy prend l'adb du SDK, sinon les deux versions se coupent mutuellement
        export ADB="$ANDROID_HOME/platform-tools/adb"
        export PATH="$JAVA_HOME/bin:$PATH:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator"
      fi
    '';

    file = lib.mkIf isDarwin {
      ".zprofile".source = ../home/.zprofile;
      ".zshenv".source = ../home/.zshenv;
    };
  };

  xdg.dataFile."fish/hm-session-vars.fish".source = pkgs.runCommand "hm-session-vars.fish" { } ''
    ${pkgs.babelfish}/bin/babelfish < ${config.home.sessionVariablesPackage}/etc/profile.d/hm-session-vars.sh > $out
  '';

  programs.bash = {
    enable = true;
    package = null;
    enableCompletion = false;
    shellOptions = [ ];
    bashrcExtra = ''
      if [ -f /etc/bashrc ]; then
          . /etc/bashrc
      fi
      . "${sessionVars}"
    '';
    shellAliases = {
      neofetch = "fastfetch";
      yt = "mpv --no-video --cache=yes --demuxer-readahead-secs=20";
    };
    initExtra = ''
      if [ -d ~/.bashrc.d ]; then
          for rc in ~/.bashrc.d/*; do
              if [ -f "$rc" ]; then
                  . "$rc"
              fi
          done
      fi
      unset rc

      if command -v fnm >/dev/null; then
          eval "$(fnm env --use-on-cd --shell bash)"
      fi

      if [ -z "$SSH_AUTH_SOCK" ]; then
          export SSH_AUTH_SOCK="$HOME/.ssh/agent.sock"
          ssh-add -l >/dev/null 2>&1
          if [ $? -eq 2 ]; then
              rm -f "$SSH_AUTH_SOCK"
              ssh-agent -a "$SSH_AUTH_SOCK" >/dev/null
          fi
      fi
    '';
  };

}
