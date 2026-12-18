# macOS: Homebrew
if [ -x /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

export GOPATH="$HOME/go"
# Fedora force GOTOOLCHAIN=local: on laisse Go télécharger la version qu'un module exige
export GOTOOLCHAIN=auto
export BUN_INSTALL="$HOME/.bun"
export EDITOR=nvim
export NPM_CONFIG_PREFIX="$HOME/.local"

path_prepend() {
    case ":$PATH:" in
    *":$1:"*) ;;
    *) PATH="$1:$PATH" ;;
    esac
}
path_append() {
    case ":$PATH:" in
    *":$1:"*) ;;
    *) PATH="$PATH:$1" ;;
    esac
}

path_append "$GOPATH/bin"
path_append "$HOME/.cabal/bin"
path_prepend "$HOME/.cargo/bin"
path_prepend "$HOME/.deno/bin"
path_prepend "$HOME/.ghcup/bin"
path_prepend "$BUN_INSTALL/bin"
path_prepend "$HOME/bin"
path_prepend "$HOME/.local/bin"
# Android en ligne de commande, sans Android Studio (Linux)
if [ -d "$HOME/Android/Sdk" ]; then
    export ANDROID_HOME="$HOME/Android/Sdk"
    # React Native compile avec un JDK 17.
    export JAVA_HOME="$HOME/.local/share/jdk/jdk-17.0.21.1+2"
    # scrcpy prend l'adb du SDK, sinon les deux versions se coupent mutuellement.
    export ADB="$ANDROID_HOME/platform-tools/adb"
    path_prepend "$JAVA_HOME/bin"
    path_append "$ANDROID_HOME/cmdline-tools/latest/bin"
    path_append "$ANDROID_HOME/platform-tools"
    path_append "$ANDROID_HOME/emulator"
fi
export PATH
unset -f path_prepend path_append
