# shellcheck shell=bash
# Nouvelle machine: outils, dépendances de nvim, réglages macOS

rustup_list() {
    local f="$PKG_DIR/rustup.txt"

    if [[ ! -s $f ]]; then
        f="$(find "$REPO_DIR/packages" -name rustup.txt | head -n 1)"
    fi

    echo "$f"
}

install_rust_toolchains() {
    local f
    f="$(rustup_list)"

    if [[ ! -s $f ]]; then
        rustup toolchain install stable --component rust-analyzer && rustup default stable
        return
    fi

    local name def comps targets
    local args

    while read -r name def comps targets; do
        args=()
        if [[ $comps != - ]]; then
            args+=(--component "$comps")
        fi
        if [[ $targets != - ]]; then
            args+=(--target "$targets")
        fi

        rustup toolchain install "$name" "${args[@]}" || fail "  échec de la toolchain $name"

        if [[ $def == default ]]; then
            rustup default "$name"
        fi
    done <"$f"

    return 0
}

install_rust() {
    [[ -x $HOME/.cargo/bin/rustup ]] && return 0
    ask "Installer Rust (rustup et les toolchains de rustup.txt) ?" || return 0

    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs |
        sh -s -- -y --no-modify-path --default-toolchain none || fail "  échec de rustup"

    PATH="$HOME/.cargo/bin:$PATH"

    if have rustup; then
        install_rust_toolchains
    fi
}

install_haskell() {
    if [[ ! -x $HOME/.ghcup/bin/ghcup ]] && ask "Installer Haskell (ghcup: GHC, cabal, stack, HLS) ?"; then
        curl --proto '=https' --tlsv1.2 -sSf https://get-ghcup.haskell.org |
            BOOTSTRAP_HASKELL_NONINTERACTIVE=1 BOOTSTRAP_HASKELL_INSTALL_HLS=1 sh ||
            fail "  échec de ghcup"
    fi

    [[ -x $HOME/.ghcup/bin/ghcup ]] || return 0
    PATH="$HOME/.ghcup/bin:$HOME/.cabal/bin:$PATH"

    if ! have cabal-fmt && ask "Compiler cabal-fmt (plusieurs minutes) ?"; then
        { cabal update && cabal install cabal-fmt --allow-newer=base; } || fail "  échec de cabal-fmt"
    fi
}

install_node() {
    have fnm && return 0
    ask "Installer fnm et la dernière LTS de Node ?" || return 0

    brew install fnm || fail "  échec de fnm"

    if have fnm; then
        { fnm install --lts && fnm default lts-latest; } || fail "  échec de l'installation de Node"
    fi
}

install_deno() {
    [[ -x $HOME/.deno/bin/deno ]] && return 0
    ask "Installer Deno ?" || return 0

    curl -fsSL https://deno.land/install.sh | sh -s -- -y --no-modify-path || fail "  échec de deno"
}

install_tools() {
    if [[ $OS == linux ]]; then
        have rustup && install_rust_toolchains
        return 0
    fi

    info "Outils hors gestionnaire de paquets..."

    install_rust
    install_haskell
    install_node
    install_deno
}

install_base() {
    [[ $OS == macos ]] || return 0
    have brew || die "Homebrew introuvable (bootstrap.sh l'installe)"

    info "Installation des dépendances de base..."
    brew install git rsync bash fish neovim gitleaks
    brew install --cask kitty font-jetbrains-mono-nerd-font

    install_nvim_deps
}

# Dépendances de la config nvim.
# À garder en phase avec lua/configs/health.lua (:checkhealth configs).
#   go, npm, python3       paquets Mason
#   tree-sitter, gcc       parsers de nvim-treesitter
#   magick, ffmpeg         image.nvim, aperçu des vidéos
# via home-manager:
#   rg, fd                 picker et explorateur de Snacks
#   lazygit                <leader>gg
install_nvim_deps() {
    info "Dépendances de la config nvim..."
    brew install go node tree-sitter-cli imagemagick ffmpeg
}

cmd_defaults() {
    [[ $OS == macos ]] || die "dot defaults: macOS seulement"

    info "Réglages macOS (packages/macos/defaults.sh)..."
    bash "$PKG_DIR/defaults.sh"
    ok "Réglages appliqués (l'apparence et le clavier peuvent demander de rouvrir la session)."
}

switch_to_fish() {
    [[ $OS == linux ]] && return 0
    [[ $(dscl . -read "/Users/$USER" UserShell | awk '{ print $2 }') == */fish ]] && return 0
    ask "Passer à fish comme shell par défaut ?" || return 0

    local fish
    fish="$(command -v fish)"

    if ! grep -qx "$fish" /etc/shells; then
        echo "$fish" | sudo tee -a /etc/shells >/dev/null
    fi

    chsh -s "$fish"
}

nix_bin() {
    if have nix; then
        command -v nix
    elif [[ -x /nix/var/nix/profiles/default/bin/nix ]]; then
        echo /nix/var/nix/profiles/default/bin/nix
    else
        return 1
    fi
}

install_nix() {
    nix_bin >/dev/null && return 0
    info "Nix (installeur officiel)..."
    sh <(curl -fsSL https://nixos.org/nix/install) --daemon </dev/tty
}

hm_switch() {
    if [[ $OS == linux ]]; then
        info "nixos-rebuild switch (système et home-manager)..."
        sudo nixos-rebuild switch --flake "$REPO_DIR#$(hostname -s)" ||
            fail "  échec de nixos-rebuild (une config $(hostname -s) existe-t-elle dans flake.nix ?)"
        return 0
    fi

    local nix
    nix="$(nix_bin)" || return 0
    PATH="${nix%/*}:$PATH"
    export NIX_CONFIG="extra-experimental-features = nix-command flakes"

    info "home-manager switch..."
    if have home-manager; then
        home-manager switch --flake "$REPO_DIR" "$@"
    else
        "$nix" --extra-experimental-features 'nix-command flakes' \
            run home-manager/master -- switch --flake "$REPO_DIR" "$@"
    fi || fail "  échec de home-manager switch (une config $USER@$(hostname -s) existe-t-elle dans flake.nix ?)"
}

setup_home_manager() {
    if [[ $OS == linux ]]; then
        hm_switch
        return 0
    fi

    if ! install_nix; then
        fail "  échec de l'installation de Nix, home-manager non lancé"
        return 0
    fi

    nix_bin >/dev/null || {
        fail "  nix introuvable après installation"
        return 0
    }

    mkdir -p "$HOME/.config"
    [[ -e $HOME/.config/home-manager ]] || ln -s "$REPO_DIR" "$HOME/.config/home-manager"

    hm_switch -b bak
}

install_dot_command() {
    mkdir -p "$HOME/.local/bin"
    ln -sf "$REPO_DIR/dot" "$HOME/.local/bin/dot"
    ok "Commande « dot » disponible dans ~/.local/bin"
}

final_hints() {
    if ! compgen -G "$HOME/.ssh/id_*" >/dev/null; then
        info "Pas de clé SSH: copiez ~/.ssh depuis l'ancienne machine, sinon « dot push » ne pourra pas pousser."
    fi

    if [[ $OS == macos && ! -f $HOME/.gitconfig ]]; then
        info "Pas de ~/.gitconfig: « git lfs install » pour git-lfs (non suivi par dotfiles)."
    fi
}

cmd_install() {
    [[ $(id -u) -eq 0 ]] && die "ne pas lancer en root"

    install_base
    cmd_apply
    setup_home_manager

    install_tools
    install_packages
    cmd_apply

    info "nvim (plugins, parsers, paquets Mason)..."
    nvim_maint install

    if [[ $OS == macos ]]; then
        cmd_defaults
    fi

    install_dot_command
    switch_to_fish

    ok "Installation terminée."
    final_hints
}
