# shellcheck shell=bash
# dot upgrade

npm_pinned() {
    pkg_npm | { grep '.@' || true; } | sed 's/@[^@]*$//'
}

# Met à jour seulement les paquets npm globaux en retard.
# Deux exceptions:
# - les préversions notées nom@version par pkg_npm, qui passeraient à la dernière stable;
# - npm lui-même, qui suit Node (brew upgrade).
npm_outdated() {
    local npm=$1
    local pinned
    mapfile -t pinned < <(npm_pinned)

    { "$npm" outdated -g --json 2>/dev/null || true; } | python3 -I -c '
import json, sys

pinned = set(sys.argv[1:]) | {"npm"}
outdated = json.loads(sys.stdin.read() or "{}")

for name, info in sorted(outdated.items()):
    if name not in pinned and info.get("current") != info.get("latest"):
        print(f"{name}@latest")
' "${pinned[@]}"
}

upgrade_npm() {
    local npm
    npm="$(system_npm)" || return 0

    info "Paquets npm globaux..."

    local pkgs
    mapfile -t pkgs < <(npm_outdated "$npm")

    if ((${#pkgs[@]} == 0)); then
        info "  à jour"
        return 0
    fi

    "$npm" install -g "${pkgs[@]}" || fail "  échec de la mise à jour npm"
}

upgrade_system() {
    [[ $OS == macos ]] || return 0

    info "Paquets système..."
    { brew update && brew upgrade; } || fail "  échec de brew upgrade"
}

upgrade_rust() {
    have rustup || return 0

    info "Rust (toolchains, puis outils cargo)..."
    rustup update || fail "  échec de rustup update"

    if [[ $OS == macos ]] && have cargo; then
        install_cargo_tools <(pkg_cargo)
    fi
}

upgrade_haskell() {
    have ghcup || return 0

    info "Haskell (versions recommandées)..."
    ghcup upgrade || fail "  échec de ghcup upgrade"

    export GHCUP_SKIP_UPDATE_CHECK=1

    local tool
    for tool in ghc hls cabal stack; do
        if ghcup list -t "$tool" -c installed -r 2>/dev/null | grep -qw recommended; then
            ghcup set "$tool" recommended || fail "  échec de $tool"
        else
            ghcup install "$tool" recommended --set || fail "  échec de $tool"
        fi
    done
}

upgrade_node() {
    have fnm || return 0

    info "Node (dernière LTS via fnm)..."

    local lts
    lts="$(fnm ls-remote --lts --latest 2>/dev/null | awk '{ print $1 }' || true)"

    if [[ -n $lts ]] && fnm list | grep -qw "$lts"; then
        info "  $lts, dernière LTS, déjà installée"
    else
        fnm install --lts || fail "  échec de fnm"
    fi
}

upgrade_deno() {
    local deno="$HOME/.deno/bin/deno"
    [[ -x $deno ]] || return 0

    "$deno" upgrade || fail "  échec de deno upgrade"
}

upgrade_completions() {
    have fish || return 0

    info "Complétions fish (pages de manuel)..."
    fish -c fish_update_completions >/dev/null || fail "  échec de fish_update_completions"
}

clean_go_toolchains() {
    have go || return 0

    local base dirs
    base="$(go env GOMODCACHE)/golang.org"
    mapfile -t dirs < <(find "$base" -maxdepth 1 -name "toolchain@*" 2>/dev/null | sort -V)
    ((${#dirs[@]} > 1)) || return 0

    local d v
    for d in "${dirs[@]:0:${#dirs[@]}-1}"; do
        v="${d##*/toolchain@}"
        info "  Go: suppression de l'ancienne toolchain ${v#v0.0.1-}"
        chmod -R u+w "$d"
        rm -rf "$d" "$(go env GOMODCACHE)/cache/download/golang.org/toolchain/@v/$v".*
    done
}

keep_old_pins() {
    OLD_PINS="$(mktemp -d)"
    cp "$REPO_DIR/flake.lock" "$REPO_DIR"/nix/pkgs/ladybird{.json,-cargo.lock} "$OLD_PINS"
    trap 'restore_old_pins; forget_old_pins' EXIT
}

restore_old_pins() {
    cp "$OLD_PINS/flake.lock" "$REPO_DIR/"
    cp "$OLD_PINS"/ladybird* "$REPO_DIR/nix/pkgs/"
}

forget_old_pins() {
    trap - EXIT
    rm -rf "$OLD_PINS"
}

set_ladybird_panels() {
    local pin=$1 filter=$2 new
    new="$(jq "$filter" "$pin")" && printf '%s\n' "$new" >"$pin"
}

install_official_ladybird() {
    local nix=$1 old=$2 pin=$3
    [[ $(jq -r .version "$pin") != "$(jq -r .version "$old")" ]] || return 1
    ask "  Installer la version officielle en attendant, sans les panneaux ?" || return 1

    "$nix" build --no-link "$REPO_DIR#ladybird" &&
        set_ladybird_panels "$pin" '.panneaux.suspendus = true'
}

upgrade_ladybird() {
    [[ $OS == linux ]] || return 0

    local nix=$1
    local pkgs="$REPO_DIR/nix/pkgs"
    local out log error="" broken=""
    log="$(mktemp --suffix=.log)"
    keep_old_pins

    info "Ladybird..."
    if ! python3 -I "$REPO_DIR/lib/update-ladybird.py" "$pkgs"; then
        error="la recherche d'une version de Ladybird a échoué"
    elif cmp -s "$OLD_PINS/ladybird.json" "$pkgs/ladybird.json"; then
        info "  à jour"
    elif ! "$nix" flake update --flake "$REPO_DIR" nixpkgs-ladybird; then
        error="nixpkgs-ladybird ne se met pas à jour"
    elif ! out="$(ladybird_nix_build "$nix" "$log" --no-link --print-out-paths)"; then
        broken="la nouvelle version de Ladybird ne se construit pas avec les panneaux"
        warn "  journal complet: $log"
    elif ! "$nix" run "$REPO_DIR#ladybird-essais" -- "$out/bin/ladybird" &&
        ! ask "  Des essais échouent (ci-dessus). Installer quand même cette version ?"; then
        broken="la nouvelle version de Ladybird ne passe pas les essais"
    else
        set_ladybird_panels "$pkgs/ladybird.json" 'del(.panneaux.suspendus)'
    fi

    if [[ -n $broken ]]; then
        warn "  $broken"
        install_official_ladybird "$nix" "$OLD_PINS/ladybird.json" "$pkgs/ladybird.json" || error="$broken"
    fi

    if [[ -n $error ]]; then
        restore_old_pins
        fail "  $error, l'ancienne est gardée"
    elif [[ $(jq .panneaux.suspendus "$pkgs/ladybird.json") == true ]]; then
        fail "  Ladybird est installé sans les panneaux: rebaser $LADYBIRD_BRANCH, puis « dot ladybird »"
    fi
    [[ $broken == *"ne se construit pas"* ]] || rm -f "$log"
    forget_old_pins
}

flake_inputs() {
    python3 -I -c '
import json, sys

lock = json.load(open(sys.argv[1]))
print(*lock["nodes"][lock["root"]]["inputs"], sep="\n")
' "$REPO_DIR/flake.lock"
}

show_nix_changes() {
    local old=$1
    local new
    new="$(readlink -f /run/current-system)"
    [[ $old != "$new" ]] && have nvd || return 0

    info "Paquets Nix changés:"
    nvd diff "$old" "$new" || fail "  échec de nvd"
}

nix_to_compile() {
    local nix=$1 drv=$2
    local drvs
    mapfile -t drvs < <("$nix" build --dry-run --no-link "$drv^*" 2>&1 | grep -oE '/nix/store/[^ ]+\.drv$')
    ((${#drvs[@]})) || return 0

    "$nix" derivation show "${drvs[@]}" | python3 -I -c '
import json, sys

shown = json.load(sys.stdin)
for drv in shown.get("derivations", shown).values():
    attrs = {**drv.get("env", {}), **(drv.get("structuredAttrs") or {})}
    has_source = attrs.get("src") or attrs.get("srcs")
    if has_source and not attrs.get("preferLocalBuild") and not attrs.get("outputHash"):
        print(drv["name"])
'
}

build_system() {
    local nix=$1
    local drv names
    drv="$("$nix" path-info --derivation "$REPO_DIR#nixosConfigurations.$(hostname -s).config.system.build.toplevel")" || return 1

    names="$(nix_to_compile "$nix" "$drv")" || warn "  impossible de savoir ce qui sera compilé"
    if [[ -n $names ]]; then
        warn "  Absents du cache, à compiler ici (cela peut être long):"
        printf '    %s\n' "${names//$'\n'/$'\n    '}" >&2
        ask "  Compiler quand même ?" || return 2
    fi

    "$nix" build --no-link "$drv^*"
}

upgrade_nix() {
    local nix
    nix="$(nix_bin)" || return 0
    local -x NIX_CONFIG="extra-experimental-features = nix-command flakes"

    info "Nix (flake.lock)..."
    local inputs
    mapfile -t inputs < <(flake_inputs | grep -vx nixpkgs-ladybird)

    keep_old_pins
    "$nix" flake update --flake "$REPO_DIR" "${inputs[@]}" || {
        forget_old_pins
        fail "  échec de nix flake update"
        return 0
    }

    if [[ $OS == linux ]]; then
        local status=0
        build_system "$nix" || status=$?
        ((status == 0)) || restore_old_pins
        case $status in
        0) ;;
        2) info "  mise à jour reportée, les anciennes versions sont gardées" ;;
        *) fail "  le système ne se construit pas avec les nouvelles versions, les anciennes sont gardées" ;;
        esac
    fi

    forget_old_pins

    upgrade_ladybird "$nix"

    local before
    before="$(readlink -f /run/current-system || true)"
    hm_switch
    [[ $OS != linux ]] || show_nix_changes "$before"
}

cmd_upgrade() {
    upgrade_system
    upgrade_nix
    upgrade_rust
    upgrade_haskell
    upgrade_node
    upgrade_npm
    upgrade_deno
    upgrade_completions

    info "nvim (plugins, parsers, paquets Mason)..."
    nvim_maint upgrade
    clean_go_toolchains

    ok "Terminé. lazy-lock.json et flake.lock ont pu changer: « dot push » pour les enregistrer."
}
